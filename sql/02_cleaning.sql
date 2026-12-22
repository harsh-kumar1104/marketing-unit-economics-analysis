-- 02_cleaning.sql
-- Typed tables with keys. Raw data is never changed; every fix is visible here.
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS core CASCADE; CREATE SCHEMA core;
CREATE TABLE core.fx AS SELECT currency, usd_per_unit::numeric AS usd_per_unit FROM raw.fx_rates; ALTER TABLE core.fx ADD PRIMARY KEY (currency);

-- Channel, country and theme only exist inside the campaign name: PLATFORM_COUNTRY_TYPE_THEME, typed with dashes or in lower case now and then.
CREATE TABLE core.campaigns AS
SELECT campaign_id, platform, n AS campaign_name, start_date::date, CASE WHEN split_part(n, '_', 3) = 'SOCIAL' THEN 'Paid Social' WHEN split_part(n, '_', 4) LIKE 'BRAND%' THEN 'Brand Search' ELSE 'Paid Search' END AS channel,
       CASE split_part(n, '_', 2) WHEN 'US' THEN 'United States' WHEN 'CA' THEN 'Canada' WHEN 'UK' THEN 'United Kingdom' WHEN 'AU' THEN 'Australia' WHEN 'IN' THEN 'India' END AS country, initcap(split_part(n, '_', 4)) AS theme
FROM (SELECT *, replace(upper(trim(campaign_name)), '-', '_') AS n FROM raw.campaigns) c;
ALTER TABLE core.campaigns ADD PRIMARY KEY (campaign_id);

-- Meta exports dates as DD/MM/YYYY, Google as YYYY-MM-DD. The India search account reports in INR.
CREATE TABLE core.spend AS
SELECT DISTINCT CASE WHEN s.date LIKE '%/%' THEN to_date(s.date, 'DD/MM/YYYY') ELSE s.date::date END AS day, s.campaign_id, s.impressions::int, s.clicks::int, round(s.spend::numeric * f.usd_per_unit, 4) AS spend_usd, s.platform_conversions::int, 'Platform export' AS source
FROM raw.ad_spend s JOIN core.fx f USING (currency);

-- The invoices are the control total. Where the export is short, the missing days are filled with each campaign's share of that month, so that the month agrees with the invoice.
INSERT INTO core.spend
WITH inv AS (SELECT to_date(invoice_month, 'YYYY-MM') AS month, platform, sum(amount::numeric * usd_per_unit) AS usd FROM raw.invoices JOIN core.fx USING (currency) GROUP BY 1, 2),
ex AS (SELECT date_trunc('month', s.day)::date AS month, c.platform, sum(spend_usd) AS usd FROM core.spend s JOIN core.campaigns c USING (campaign_id) GROUP BY 1, 2),
short AS (SELECT month, platform, inv.usd - ex.usd AS gap FROM inv JOIN ex USING (month, platform) WHERE inv.usd - ex.usd > 1),
days AS (SELECT s.month, s.platform, s.gap, d::date AS day, count(*) OVER (PARTITION BY s.month, s.platform) AS n FROM short s CROSS JOIN LATERAL generate_series(s.month, s.month + interval '1 month' - interval '1 day', interval '1 day') d
         WHERE NOT EXISTS (SELECT 1 FROM core.spend x JOIN core.campaigns c USING (campaign_id) WHERE x.day = d::date AND c.platform = s.platform)),
share AS (SELECT date_trunc('month', s.day)::date AS month, c.platform, s.campaign_id, sum(spend_usd) / sum(sum(spend_usd)) OVER (PARTITION BY date_trunc('month', s.day)::date, c.platform) AS p FROM core.spend s JOIN core.campaigns c USING (campaign_id) GROUP BY 1, 2, 3)
SELECT d.day, h.campaign_id, NULL, NULL, round(d.gap / d.n * h.p, 4), NULL, 'Filled from invoice' FROM days d JOIN share h USING (month, platform);
ALTER TABLE core.spend ADD PRIMARY KEY (day, campaign_id), ADD FOREIGN KEY (campaign_id) REFERENCES core.campaigns;

CREATE TABLE core.touches AS
SELECT t.lead_id, t.touched_at_utc::timestamp AT TIME ZONE 'UTC' AS touched_at, CASE lower(replace(t.channel, '_', ' ')) WHEN 'paid social' THEN 'Paid Social' WHEN 'organic' THEN 'Organic' WHEN 'brand search' THEN 'Brand Search' ELSE t.channel END AS channel, t.campaign_id,
       row_number() OVER (PARTITION BY t.lead_id ORDER BY t.touched_at_utc::timestamp, t.channel) AS touch_no, count(*) OVER (PARTITION BY t.lead_id) AS touches FROM raw.touchpoints t;
ALTER TABLE core.touches ADD PRIMARY KEY (lead_id, touch_no);

-- "google" can mean brand or non-brand search, so the campaign decides. A missing campaign ID is recovered from the touch recorded at the same second.
CREATE TABLE core.leads AS
SELECT l.lead_id, l.created_at, l.created_at::date AS day, date_trunc('month', l.created_at)::date AS month, l.country, coalesce(c.channel, l.source_channel) AS channel, c.campaign_id, l.campaign_id IS NULL AND c.campaign_id IS NOT NULL AS campaign_recovered
FROM (SELECT DISTINCT lead_id, created_at_utc::timestamp AT TIME ZONE 'UTC' AS created_at, CASE trim(country) WHEN 'USA' THEN 'United States' WHEN 'US' THEN 'United States' WHEN 'UK' THEN 'United Kingdom' ELSE trim(country) END AS country, campaign_id,
        CASE WHEN lower(trim(utm_source)) IN ('google', 'adwords') THEN 'Paid Search' WHEN lower(trim(utm_source)) IN ('facebook', 'fb', 'instagram', 'ig', 'meta') THEN 'Paid Social' WHEN lower(trim(utm_source)) IN ('organic', 'seo') THEN 'Organic'
             WHEN lower(trim(utm_source)) IN ('referral', 'refer_a_friend') THEN 'Referral' WHEN lower(trim(utm_source)) IN ('affiliate', 'partner') THEN 'Affiliate' WHEN utm_source IS NULL OR lower(trim(utm_source)) IN ('direct', '(direct)') THEN 'Direct' END AS source_channel
      FROM raw.leads WHERE lead_id NOT LIKE 'TEST%') l
LEFT JOIN LATERAL (SELECT campaign_id FROM core.touches t WHERE t.lead_id = l.lead_id AND t.touched_at = l.created_at AND t.campaign_id IS NOT NULL LIMIT 1) r ON l.campaign_id IS NULL
LEFT JOIN core.campaigns c ON c.campaign_id = coalesce(l.campaign_id, CASE WHEN l.source_channel IN ('Paid Search', 'Paid Social') THEN r.campaign_id END);
ALTER TABLE core.leads ADD PRIMARY KEY (lead_id), ADD FOREIGN KEY (campaign_id) REFERENCES core.campaigns;

CREATE TABLE core.orders AS SELECT DISTINCT order_id, lead_id, order_no::int, ordered_at_utc::timestamp AT TIME ZONE 'UTC' AS ordered_at, lessons::int, regexp_replace(amount_usd, '[$,]', '', 'g')::numeric AS amount_usd FROM raw.orders;
ALTER TABLE core.orders ADD PRIMARY KEY (order_id), ADD FOREIGN KEY (lead_id) REFERENCES core.leads;
CREATE TABLE core.other_costs AS SELECT to_date(month, 'YYYY-MM') AS month, channel, cost_type, amount_usd::numeric AS amount_usd FROM raw.other_costs;
CREATE TABLE core.budget_plan AS SELECT to_date(month, 'YYYY-MM') AS month, channel, planned_usd::numeric AS planned_usd FROM raw.budget_plan;
ANALYZE;
