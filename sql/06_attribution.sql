-- 06_attribution.sql
-- Who gets the credit, and what the platforms claim.
SET timezone = 'UTC';

-- name: q08_platform_claims
WITH a AS (SELECT to_char(s.day, 'YYYY"-Q"Q') AS quarter, c.platform, sum(s.platform_conversions) AS claimed FROM core.spend s JOIN core.campaigns c USING (campaign_id) WHERE s.day >= date '2025-07-01' GROUP BY 1, 2),
b AS (SELECT quarter, CASE WHEN channel = 'Paid Social' THEN 'META' ELSE 'GOOG' END AS platform, count(*) AS customers FROM mart.customers WHERE channel IN ('Paid Search', 'Brand Search', 'Paid Social') GROUP BY 1, 2)
SELECT quarter, CASE platform WHEN 'META' THEN 'Meta' ELSE 'Google' END AS platform, claimed AS claimed_by_platform, customers AS customers_in_our_records, round(claimed::numeric / customers, 2) AS claimed_per_customer FROM a JOIN b USING (quarter, platform) ORDER BY 2, 1;

-- name: q09_attribution_models
WITH l AS (SELECT channel, count(*) AS n FROM mart.customers WHERE month >= date '2025-07-01' GROUP BY 1), c AS (SELECT cr.channel, sum(first_click) AS f, sum(last_click) AS l, sum(linear) AS li, sum(position_based) AS p FROM mart.credit cr JOIN mart.customers cu USING (customer_id) WHERE cu.month >= date '2025-07-01' GROUP BY 1)
SELECT channel, coalesce(l.n, 0) AS lead_source, round(c.f) AS first_click, round(c.l) AS last_click, round(c.li) AS linear, round(c.p) AS position_based, round(100 * (c.l - c.f) / nullif(c.f, 0), 1) AS last_vs_first_pct FROM c LEFT JOIN l USING (channel) ORDER BY position_based DESC;

-- name: q10_first_touch_behind_last_click
-- Brand search and direct close the sale. Who opened it?
SELECT b.channel AS last_click, a.channel AS first_click, count(*) AS customers, round(100.0 * count(*) / sum(count(*)) OVER (PARTITION BY b.channel), 1) AS share_pct
FROM mart.credit a JOIN mart.credit b USING (customer_id) WHERE a.n = 1 AND b.n = b.k AND b.channel IN ('Brand Search', 'Direct') GROUP BY 1, 2 ORDER BY 1, 3 DESC;

-- name: q11_path_length
SELECT least(k, 5) AS touches, count(*) AS customers, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS share_pct FROM mart.credit WHERE n = 1 GROUP BY 1 ORDER BY 1;

-- name: q12_top_paths
SELECT path, count(*) AS customers, round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS share_pct FROM (SELECT customer_id, string_agg(channel, ' > ' ORDER BY n) AS path FROM mart.credit GROUP BY 1 HAVING count(*) > 1) p GROUP BY 1 ORDER BY 2 DESC LIMIT 12;
