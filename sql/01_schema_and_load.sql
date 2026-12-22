-- 01_schema_and_load.sql
-- Loads every export as plain text. Run from the repository root:  psql -d marketing_economics -f sql/01_schema_and_load.sql
SET timezone = 'UTC';
DROP SCHEMA IF EXISTS raw CASCADE; CREATE SCHEMA raw;
CREATE TABLE raw.ad_spend (date text, platform text, campaign_id text, impressions text, clicks text, spend text, currency text, platform_conversions text);
CREATE TABLE raw.campaigns (campaign_id text, platform text, campaign_name text, start_date text);
CREATE TABLE raw.invoices (invoice_month text, platform text, currency text, amount text);
CREATE TABLE raw.leads (lead_id text, created_at_utc text, country text, utm_source text, campaign_id text);
CREATE TABLE raw.touchpoints (lead_id text, touched_at_utc text, channel text, campaign_id text);
CREATE TABLE raw.orders (order_id text, lead_id text, order_no text, ordered_at_utc text, lessons text, amount_usd text);
CREATE TABLE raw.other_costs (month text, channel text, cost_type text, amount_usd text);
CREATE TABLE raw.budget_plan (month text, channel text, planned_usd text);
CREATE TABLE raw.fx_rates (currency text, usd_per_unit text);
\copy raw.ad_spend     FROM 'data/raw/ad_spend_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.campaigns    FROM 'data/raw/campaigns_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.invoices     FROM 'data/raw/platform_invoices.csv' WITH (FORMAT csv, HEADER true)
\copy raw.leads        FROM PROGRAM 'gzip -dc data/raw/leads_raw.csv.gz' WITH (FORMAT csv, HEADER true)
\copy raw.touchpoints  FROM PROGRAM 'gzip -dc data/raw/touchpoints_raw.csv.gz' WITH (FORMAT csv, HEADER true)
\copy raw.orders       FROM 'data/raw/orders_raw.csv' WITH (FORMAT csv, HEADER true)
\copy raw.other_costs  FROM 'data/raw/other_channel_costs.csv' WITH (FORMAT csv, HEADER true)
\copy raw.budget_plan  FROM 'data/raw/budget_plan.csv' WITH (FORMAT csv, HEADER true)
\copy raw.fx_rates     FROM 'data/raw/fx_rates.csv' WITH (FORMAT csv, HEADER true)
