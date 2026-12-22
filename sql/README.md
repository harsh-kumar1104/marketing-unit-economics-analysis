# Query index

Run the files in number order. `python/02_run_sql.py` does this and saves each named query to `analysis/query_results/`.

| File | Purpose |
|---|---|
| `01_schema_and_load.sql` | Loads the exports as plain text |
| `02_cleaning.sql` | Typed tables with keys, spend repaired against the invoices |
| `03_mart.sql` | One row per customer, monthly cost table, 180-day value, attribution credits |
| `04_quality_checks.sql` | `dq01` defects, `qa01` 14 pass or fail checks |

| Query | Business question |
|---|---|
| `q01_quarterly_overview` | Is marketing getting more or less efficient? |
| `q02_channel_scorecard` | What does each channel cost and bring? |
| `q03_paid_channels_by_country` | Where do paid channels work? |
| `q04_cac_by_quarter` | When did the cost per customer rise, and where? |
| `q05_value_trap` | Are new customers worth less? |
| `q06_payback_curve` | How long does it take to earn the cost back? |
| `q07_extra_customer_cost` | What did each extra customer cost? |
| `q08_platform_claims` | Do platform reports agree with the records? |
| `q09_attribution_models` | Who gets credit under five rules? |
| `q10_first_touch_behind_last_click` | Who opened the sales that brand search closed? |
| `q11_path_length`, `q12_top_paths` | How do customers move between channels? |
| `q13_campaign_scorecard` | Which campaigns should stop? |
| `q14_social_themes` | Do cheap leads become customers? |
| `q15_plan_vs_actual` | Who went over plan? |
| `q16_weekly_curve_data` | Input for the response curves |
| `q17_budget_cells` | Where does each channel and country stand now? |
| `q18_longer_horizon` | Would a 12-month view change the answer? |
