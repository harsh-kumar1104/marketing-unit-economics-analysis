-- 03_mart.sql
-- One row per customer, and one row per month, channel and country with every cost.
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS mart CASCADE; CREATE SCHEMA mart;
CREATE TABLE mart.settings AS SELECT 0.35 AS margin, 180 AS window_days, timestamptz '2026-10-01' AS cutoff;   -- 35% of revenue is left after tutor pay (assumption)

CREATE TABLE mart.customers AS
WITH o AS (SELECT lead_id, min(ordered_at) AS first_order_at, max(amount_usd) FILTER (WHERE order_no = 1) AS first_order_usd, sum(amount_usd) AS revenue_to_date, count(*) AS orders FROM core.orders GROUP BY 1)
SELECT l.lead_id AS customer_id, l.country, CASE WHEN l.country = 'India' THEN 'India' ELSE 'Other markets' END AS market, l.channel, l.campaign_id, l.created_at AS lead_at, o.first_order_at, date_trunc('month', o.first_order_at)::date AS month, to_char(o.first_order_at, 'YYYY"-Q"Q') AS quarter, o.orders, o.first_order_usd, o.revenue_to_date,
       o.first_order_at + interval '180 days' <= (SELECT cutoff FROM mart.settings) AS full_180_days, (SELECT sum(x.amount_usd) FROM core.orders x WHERE x.lead_id = l.lead_id AND x.ordered_at < o.first_order_at + interval '180 days') AS revenue_180d
FROM o JOIN core.leads l USING (lead_id);
ALTER TABLE mart.customers ADD PRIMARY KEY (customer_id), ADD COLUMN contribution_180d numeric; UPDATE mart.customers SET contribution_180d = revenue_180d * (SELECT margin FROM mart.settings);

-- Costs without a country (content, rewards, commission) are shared by the number of new customers in that month and channel.
CREATE TABLE mart.monthly AS
WITH k AS (SELECT m::date AS month, ch AS channel, c AS country FROM generate_series('2025-06-01'::date, '2026-09-01'::date, interval '1 month') m CROSS JOIN unnest(ARRAY['Paid Search', 'Brand Search', 'Paid Social', 'Organic', 'Referral', 'Affiliate', 'Direct']) ch CROSS JOIN unnest(ARRAY['United States', 'Canada', 'United Kingdom', 'Australia', 'India']) c),
s AS (SELECT date_trunc('month', day)::date AS month, channel, country, sum(spend_usd) AS usd FROM core.spend JOIN core.campaigns USING (campaign_id) GROUP BY 1, 2, 3), l AS (SELECT month, channel, country, count(*) AS n FROM core.leads GROUP BY 1, 2, 3), c AS (SELECT month, channel, country, count(*) AS n FROM mart.customers GROUP BY 1, 2, 3),
x AS (SELECT o.month, o.channel, c.country, o.amount_usd * c.n / sum(c.n) OVER (PARTITION BY o.month, o.channel) AS usd FROM core.other_costs o JOIN c USING (month, channel))
SELECT k.month, to_char(k.month, 'YYYY"-Q"Q') AS quarter, k.channel, k.country, coalesce(s.usd, 0) AS ad_spend_usd, coalesce(x.usd, 0) AS other_cost_usd, coalesce(s.usd, 0) + coalesce(x.usd, 0) AS cost_usd, coalesce(l.n, 0) AS leads, coalesce(c.n, 0) AS customers
FROM k LEFT JOIN s USING (month, channel, country) LEFT JOIN l USING (month, channel, country) LEFT JOIN c USING (month, channel, country) LEFT JOIN x USING (month, channel, country);
ALTER TABLE mart.monthly ADD PRIMARY KEY (month, channel, country);

-- Value of a customer in the first 180 days, by channel and market. Only customers with a full 180 days count.
CREATE TABLE mart.value_180d AS SELECT channel, market, count(*) AS customers, avg(contribution_180d) AS contribution_180d, avg(revenue_180d) AS revenue_180d FROM mart.customers WHERE full_180_days GROUP BY 1, 2;
ALTER TABLE mart.value_180d ADD PRIMARY KEY (channel, market);

-- Touches up to the first order, with the credit that each attribution rule gives.
CREATE TABLE mart.credit AS
WITH t AS (SELECT t.lead_id, t.channel, row_number() OVER (PARTITION BY t.lead_id ORDER BY t.touch_no) AS n, count(*) OVER (PARTITION BY t.lead_id) AS k, t.touched_at = c.lead_at AS made_lead FROM core.touches t JOIN mart.customers c ON c.customer_id = t.lead_id WHERE t.touched_at <= c.first_order_at)
SELECT lead_id AS customer_id, channel, n, k, (n = 1)::int::numeric AS first_click, (n = k)::int::numeric AS last_click, 1.0 / k AS linear, CASE WHEN k = 1 THEN 1 WHEN k = 2 THEN 0.5 WHEN n IN (1, k) THEN 0.4 ELSE 0.2 / (k - 2) END AS position_based FROM t;
ANALYZE;
