-- 07_budget.sql
-- Campaigns, plan against actual, and the inputs for the response curves.
SET timezone = 'UTC';

-- name: q13_campaign_scorecard
-- January to September 2026. A campaign is only judged when it should have brought at least 10 customers at the average cost of its channel.
WITH s AS (SELECT campaign_id, sum(spend_usd) AS cost FROM core.spend WHERE day >= date '2026-01-01' GROUP BY 1), l AS (SELECT campaign_id, count(*) AS leads FROM core.leads WHERE day >= date '2026-01-01' GROUP BY 1), c AS (SELECT campaign_id, count(*) AS customers FROM mart.customers WHERE month >= date '2026-01-01' GROUP BY 1),
x AS (SELECT p.campaign_name, p.channel, p.country, p.theme, s.cost, coalesce(l.leads, 0) AS leads, coalesce(c.customers, 0) AS customers, v.contribution_180d AS value, sum(s.cost) OVER (PARTITION BY p.channel) / sum(coalesce(c.customers, 0)) OVER (PARTITION BY p.channel) AS channel_cac
      FROM core.campaigns p JOIN s USING (campaign_id) LEFT JOIN l USING (campaign_id) LEFT JOIN c USING (campaign_id) JOIN mart.value_180d v ON v.channel = p.channel AND v.market = CASE WHEN p.country = 'India' THEN 'India' ELSE 'Other markets' END)
SELECT campaign_name, channel, country, theme, round(cost) AS cost_usd, leads, customers, round(100.0 * customers / nullif(leads, 0), 1) AS lead_to_customer_pct, round(cost / nullif(customers, 0), 1) AS cac_usd, round(value, 1) AS value_180d_usd, round(value * customers / cost, 2) AS value_to_cac,
       CASE WHEN cost / channel_cac < 10 THEN 'Too small to judge' WHEN value * customers / cost < 0.5 THEN 'Stop' WHEN value * customers / cost < 1 THEN 'Reduce' ELSE 'Keep' END AS verdict FROM x ORDER BY cost DESC;

-- name: q14_social_themes
SELECT c.theme, round(sum(s.cost)) AS cost_usd, sum(l.n) AS leads, sum(k.n) AS customers, round(sum(s.cost) / sum(l.n), 2) AS cost_per_lead_usd, round(100.0 * sum(k.n) / sum(l.n), 1) AS lead_to_customer_pct, round(sum(s.cost) / sum(k.n), 1) AS cac_usd
FROM core.campaigns c JOIN (SELECT campaign_id, sum(spend_usd) AS cost FROM core.spend WHERE day >= date '2026-01-12' GROUP BY 1) s USING (campaign_id) JOIN (SELECT campaign_id, count(*) AS n FROM core.leads WHERE day >= date '2026-01-12' GROUP BY 1) l USING (campaign_id) JOIN (SELECT campaign_id, count(*) AS n FROM mart.customers WHERE first_order_at >= '2026-01-12' GROUP BY 1) k USING (campaign_id)
WHERE c.channel = 'Paid Social' GROUP BY 1 ORDER BY cost_per_lead_usd;

-- name: q15_plan_vs_actual
WITH a AS (SELECT month, channel, sum(ad_spend_usd) AS actual FROM mart.monthly WHERE ad_spend_usd > 0 GROUP BY 1, 2)
SELECT to_char(p.month, 'YYYY"-Q"Q') AS quarter, p.channel, round(sum(p.planned_usd)) AS planned_usd, round(sum(a.actual)) AS actual_usd, round(sum(a.actual) - sum(p.planned_usd)) AS over_plan_usd, round(100 * (sum(a.actual) / sum(p.planned_usd) - 1), 1) AS over_plan_pct
FROM core.budget_plan p JOIN a USING (month, channel) WHERE p.month >= date '2025-07-01' GROUP BY 1, 2 ORDER BY 2, 1;

-- name: q16_weekly_curve_data
-- Full weeks only. Leads from unpaid channels stand in for demand in the market.
WITH w AS (SELECT date_trunc('week', day)::date AS week, channel, country, sum(spend_usd) AS spend FROM core.spend JOIN core.campaigns USING (campaign_id) GROUP BY 1, 2, 3), l AS (SELECT date_trunc('week', day)::date AS week, channel, country, count(*) AS n FROM core.leads GROUP BY 1, 2, 3)
SELECT w.week, to_char(w.week + 3, 'YYYY-MM') AS month, w.channel, w.country, round(w.spend, 2) AS spend_usd, coalesce(l.n, 0) AS leads FROM w LEFT JOIN l USING (week, channel, country) WHERE w.week >= date '2025-06-02' AND w.week < date '2026-09-28' ORDER BY 3, 4, 1;

-- name: q17_budget_cells
-- Where each paid channel and country stands now: weekly average of the third quarter of 2026. The conversion rate uses leads from October 2025 to August 2026, so small countries are less noisy and every lead had time to buy.
WITH q AS (SELECT channel, country, sum(ad_spend_usd) / (92 / 7.0) AS spend, sum(leads) / (92 / 7.0) AS leads FROM mart.monthly WHERE quarter = '2026-Q3' AND ad_spend_usd > 0 GROUP BY 1, 2),
r AS (SELECT l.channel, l.country, count(*) AS leads, count(c.*) AS customers FROM core.leads l LEFT JOIN mart.customers c ON c.customer_id = l.lead_id WHERE l.month BETWEEN date '2025-10-01' AND date '2026-08-01' GROUP BY 1, 2)
SELECT q.channel, q.country, round(q.spend, 2) AS weekly_spend_usd, round(q.leads, 2) AS weekly_leads, r.leads AS leads_measured, round(100.0 * r.customers / r.leads, 2) AS lead_to_customer_pct, round(q.leads * r.customers / r.leads, 3) AS weekly_customers, round(v.contribution_180d, 2) AS value_180d_usd,
       round(q.spend / (q.leads * r.customers / r.leads), 1) AS cac_usd, round(v.contribution_180d * q.leads * r.customers / r.leads / q.spend, 2) AS value_to_cac
FROM q JOIN r USING (channel, country) JOIN mart.value_180d v ON v.channel = q.channel AND v.market = CASE WHEN q.country = 'India' THEN 'India' ELSE 'Other markets' END ORDER BY 1, 3 DESC;

-- name: q18_longer_horizon
-- Would a 12-month view change the answer? Only customers with a full year of history.
SELECT c.channel, count(*) AS customers, round(0.35 * avg(c.revenue_180d), 1) AS contribution_180d_usd, round(0.35 * avg(y.usd), 1) AS contribution_365d_usd, round(100 * (avg(y.usd) / avg(c.revenue_180d) - 1), 1) AS extra_pct
FROM mart.customers c JOIN LATERAL (SELECT sum(o.amount_usd) AS usd FROM core.orders o WHERE o.lead_id = c.customer_id AND o.ordered_at < c.first_order_at + interval '365 days') y ON true
WHERE c.market = 'Other markets' AND c.first_order_at + interval '365 days' <= timestamptz '2026-10-01' GROUP BY 1 ORDER BY 2 DESC;
