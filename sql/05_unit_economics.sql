-- 05_unit_economics.sql
-- What a customer costs, what a customer is worth in 180 days, and how both change. June 2025 is a warm-up month and is left out.
SET timezone = 'UTC';

-- name: q01_quarterly_overview
WITH v AS (SELECT c.quarter, avg(v.contribution_180d) AS value_180d FROM mart.customers c JOIN mart.value_180d v USING (channel, market) GROUP BY 1)
SELECT quarter, round(sum(ad_spend_usd)) AS ad_spend_usd, round(sum(cost_usd)) AS total_cost_usd, sum(leads) AS leads, sum(customers) AS customers, round(sum(cost_usd) / sum(customers), 1) AS cac_usd, round(min(value_180d), 1) AS value_180d_usd, round(min(value_180d) / (sum(cost_usd) / sum(customers)), 2) AS value_to_cac
FROM mart.monthly JOIN v USING (quarter) WHERE month >= date '2025-07-01' GROUP BY 1 ORDER BY 1;

-- name: q02_channel_scorecard
-- Third quarter of 2026. Value is the 180-day contribution of earlier customers of the same channel and market.
WITH v AS (SELECT c.channel, avg(v.contribution_180d) AS value_180d FROM mart.customers c JOIN mart.value_180d v USING (channel, market) WHERE c.quarter = '2026-Q3' GROUP BY 1)
SELECT channel, round(sum(cost_usd)) AS cost_usd, round(100 * sum(cost_usd) / sum(sum(cost_usd)) OVER (), 1) AS cost_share_pct, sum(leads) AS leads, round(sum(cost_usd) / sum(leads), 2) AS cost_per_lead_usd, sum(customers) AS customers, round(100.0 * sum(customers) / sum(sum(customers)) OVER (), 1) AS customer_share_pct,
       round(100.0 * sum(customers) / sum(leads), 1) AS lead_to_customer_pct, round(sum(cost_usd) / sum(customers), 1) AS cac_usd, round(min(value_180d), 1) AS value_180d_usd, round(min(value_180d) / nullif(sum(cost_usd) / sum(customers), 0), 2) AS value_to_cac
FROM mart.monthly JOIN v USING (channel) WHERE quarter = '2026-Q3' GROUP BY 1 ORDER BY cost_usd DESC;

-- name: q03_paid_channels_by_country
SELECT m.channel, m.country, round(sum(m.cost_usd)) AS cost_usd, sum(m.leads) AS leads, sum(m.customers) AS customers, round(sum(m.cost_usd) / sum(m.customers), 1) AS cac_usd, round(min(v.contribution_180d), 1) AS value_180d_usd, round(min(v.contribution_180d) / (sum(m.cost_usd) / sum(m.customers)), 2) AS value_to_cac
FROM mart.monthly m JOIN mart.value_180d v ON v.channel = m.channel AND v.market = CASE WHEN m.country = 'India' THEN 'India' ELSE 'Other markets' END WHERE m.quarter = '2026-Q3' AND m.ad_spend_usd > 0 GROUP BY 1, 2 ORDER BY 1, cost_usd DESC;

-- name: q04_cac_by_quarter
SELECT CASE WHEN channel = 'Paid Social' THEN channel || CASE WHEN country = 'United States' THEN ', US' ELSE ', other countries' END ELSE channel END AS channel_group, quarter, round(sum(cost_usd)) AS cost_usd, sum(leads) AS leads, sum(customers) AS customers, round(sum(cost_usd) / sum(leads), 2) AS cost_per_lead_usd, round(sum(cost_usd) / sum(customers), 1) AS cac_usd
FROM mart.monthly WHERE month >= date '2025-07-01' GROUP BY 1, 2 ORDER BY 1, 2;

-- name: q05_value_trap
-- Revenue to date always looks worse for new customers. Compared at the same age, nothing has changed.
SELECT quarter, count(*) AS customers, round(avg(revenue_to_date), 1) AS revenue_to_date_usd, round(avg(r60) FILTER (WHERE first_order_at + interval '60 days' <= timestamptz '2026-10-01'), 1) AS revenue_first_60_days_usd, round(avg(revenue_180d) FILTER (WHERE full_180_days), 1) AS revenue_first_180_days_usd, count(*) FILTER (WHERE full_180_days) AS customers_with_180_days
FROM (SELECT c.*, (SELECT sum(o.amount_usd) FROM core.orders o WHERE o.lead_id = c.customer_id AND o.ordered_at < c.first_order_at + interval '60 days') AS r60 FROM mart.customers c) c WHERE month >= date '2025-07-01' GROUP BY 1 ORDER BY 1;

-- name: q06_payback_curve
-- Contribution per customer by days since the first order, against the acquisition cost of the latest quarter.
WITH d AS (SELECT generate_series(0, 180, 30) AS day), c AS (SELECT * FROM mart.customers WHERE full_180_days AND market = 'Other markets' AND channel IN ('Paid Search', 'Paid Social', 'Brand Search', 'Organic')),
k AS (SELECT channel, sum(cost_usd) / sum(customers) AS cac FROM mart.monthly WHERE quarter = '2026-Q3' AND country <> 'India' GROUP BY 1)
SELECT c.channel, d.day, round(sum(coalesce(r.usd, 0)) / count(*) * 0.35, 1) AS contribution_usd, round(min(k.cac), 1) AS cac_q3_2026_usd, round(sum(coalesce(r.usd, 0)) / count(*) * 0.35 - min(k.cac), 1) AS after_cac_usd
FROM c CROSS JOIN d JOIN k USING (channel) LEFT JOIN LATERAL (SELECT sum(o.amount_usd) AS usd FROM core.orders o WHERE o.lead_id = c.customer_id AND o.ordered_at < c.first_order_at + make_interval(days => d.day) + interval '1 second') r ON true GROUP BY 1, 2 ORDER BY 1, 2;

-- name: q07_extra_customer_cost
-- Same season, one year apart: what did each extra customer cost?
WITH m AS (SELECT CASE WHEN channel = 'Paid Social' AND country = 'United States' THEN 'Paid Social, US' WHEN channel = 'Paid Social' THEN 'Paid Social, other countries' ELSE channel END AS channel_group, quarter, sum(cost_usd) AS cost, sum(customers) AS n FROM mart.monthly WHERE quarter IN ('2025-Q3', '2026-Q3') GROUP BY 1, 2),
p AS (SELECT coalesce(channel_group, 'All channels') AS channel_group, sum(cost) FILTER (WHERE quarter = '2025-Q3') AS c0, sum(cost) FILTER (WHERE quarter = '2026-Q3') AS c1, sum(n) FILTER (WHERE quarter = '2025-Q3') AS n0, sum(n) FILTER (WHERE quarter = '2026-Q3') AS n1 FROM m GROUP BY ROLLUP (channel_group))
SELECT channel_group, round(c0) AS cost_q3_2025_usd, round(c1) AS cost_q3_2026_usd, n0 AS customers_q3_2025, n1 AS customers_q3_2026, round(c1 - c0) AS extra_cost_usd, n1 - n0 AS extra_customers, CASE WHEN n1 > n0 AND c1 > c0 THEN round((c1 - c0) / (n1 - n0), 1) END AS cost_per_extra_customer_usd, round(c1 / n1, 1) AS average_cac_q3_2026_usd
FROM p ORDER BY channel_group = 'All channels', extra_cost_usd DESC;
