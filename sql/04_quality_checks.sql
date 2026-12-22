-- 04_quality_checks.sql

-- name: dq01_defect_summary
SELECT * FROM (VALUES
 (1, 'ad_spend', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT s.*) FROM raw.ad_spend s), 'Keep one row'),
 (2, 'ad_spend', 'Spend in INR in the India search account', (SELECT count(DISTINCT s.*) FROM raw.ad_spend s WHERE currency = 'INR'), 'Convert to USD'),
 (3, 'ad_spend', 'Dates as DD/MM/YYYY (Meta)', (SELECT count(DISTINCT s.*) FROM raw.ad_spend s WHERE date LIKE '%/%'), 'Parse as day first'),
 (4, 'ad_spend', 'Days missing from the Meta export', (SELECT count(DISTINCT day) FROM core.spend WHERE source <> 'Platform export'), 'Fill from the invoice'),
 (5, 'campaigns', 'Names in lower case or with dashes', (SELECT count(*) FROM raw.campaigns WHERE campaign_name <> replace(upper(campaign_name), '-', '_')), 'Normalise, then split'),
 (6, 'leads', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT l.*) FROM raw.leads l), 'Keep one row'),
 (7, 'leads', 'Internal test leads', (SELECT count(DISTINCT lead_id) FROM raw.leads WHERE lead_id LIKE 'TEST%'), 'Exclude'),
 (8, 'leads', 'Campaign ID missing on a paid lead', (SELECT count(*) FROM core.leads WHERE campaign_recovered), 'Recover from the touch at the same second'),
 (9, 'orders', 'Exact duplicate rows', (SELECT count(*) - count(DISTINCT o.*) FROM raw.orders o), 'Keep one row'),
 (10, 'orders', 'Amount stored with a dollar sign', (SELECT count(DISTINCT order_id) FROM raw.orders WHERE amount_usd LIKE '$%'), 'Convert to number')) v(n, table_name, defect, affected, treatment) ORDER BY n;

-- name: qa01_validation_checks
WITH c(n, check_name, expected, actual) AS (VALUES
 (1, 'Ad spend agrees with the platform invoices (USD)', (SELECT round(sum(amount::numeric * usd_per_unit)) FROM raw.invoices JOIN core.fx USING (currency)), (SELECT round(sum(spend_usd)) FROM core.spend)),
 (2, 'Months where spend and invoice differ by more than $1', 0, (SELECT count(*) FROM (SELECT to_date(invoice_month, 'YYYY-MM') AS m, platform, sum(amount::numeric * usd_per_unit) AS a FROM raw.invoices JOIN core.fx USING (currency) GROUP BY 1, 2) i JOIN (SELECT date_trunc('month', day)::date AS m, platform, sum(spend_usd) AS b FROM core.spend JOIN core.campaigns USING (campaign_id) GROUP BY 1, 2) s USING (m, platform) WHERE abs(a - b) > 1)),
 (3, 'Campaigns with channel, country and theme', (SELECT count(*) FROM raw.campaigns), (SELECT count(*) FROM core.campaigns WHERE channel IS NOT NULL AND country IS NOT NULL AND theme <> '')),
 (4, 'Unique raw leads without tests = clean leads', (SELECT count(DISTINCT lead_id) FROM raw.leads WHERE lead_id NOT LIKE 'TEST%'), (SELECT count(*) FROM core.leads)),
 (5, 'Leads without a channel', 0, (SELECT count(*) FROM core.leads WHERE channel IS NULL)),
 (6, 'Paid leads without a campaign', 0, (SELECT count(*) FROM core.leads WHERE channel IN ('Paid Search', 'Brand Search', 'Paid Social') AND campaign_id IS NULL)),
 (7, 'Lead country = campaign country', 0, (SELECT count(*) FROM core.leads l JOIN core.campaigns c USING (campaign_id) WHERE l.country <> c.country)),
 (8, 'Unique raw orders = clean orders', (SELECT count(DISTINCT order_id) FROM raw.orders), (SELECT count(*) FROM core.orders)),
 (9, 'Customers with exactly one first order', (SELECT count(DISTINCT lead_id) FROM core.orders), (SELECT count(*) FROM core.orders WHERE order_no = 1)),
 (10, 'Orders before the lead was created', 0, (SELECT count(*) FROM core.orders o JOIN core.leads l USING (lead_id) WHERE o.ordered_at < l.created_at)),
 (11, 'Monthly table: customers', (SELECT count(*) FROM mart.customers), (SELECT sum(customers) FROM mart.monthly)),
 (12, 'Monthly table: all costs (USD)', (SELECT round((SELECT sum(spend_usd) FROM core.spend) + (SELECT sum(amount_usd) FROM core.other_costs))), (SELECT round(sum(cost_usd)) FROM mart.monthly)),
 (13, 'Every attribution rule gives one credit per customer', (SELECT 4 * count(*) FROM mart.customers), (SELECT round(sum(first_click + last_click + linear + position_based)) FROM mart.credit)),
 (14, 'Revenue in the first 180 days above revenue to date', 0, (SELECT count(*) FROM mart.customers WHERE revenue_180d > revenue_to_date)))
SELECT n, check_name, expected, actual, CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS result FROM c ORDER BY n;
