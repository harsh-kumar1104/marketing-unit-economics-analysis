# Data dictionary

All tables are synthetic. Two files are gzip-compressed CSV; their first 200 rows are in [`data/raw/samples`](../raw/samples).

## Relationships

```mermaid
erDiagram
    CAMPAIGNS ||--o{ AD_SPEND : "costs"
    CAMPAIGNS ||--o{ LEADS : "brings"
    CAMPAIGNS ||--o{ TOUCHPOINTS : "shows"
    LEADS ||--|{ TOUCHPOINTS : "has"
    LEADS ||--o{ ORDERS : "becomes"
    PLATFORM_INVOICES ||--o{ AD_SPEND : "is the control total for"
    CAMPAIGNS { text campaign_id PK
                text campaign_name }
    AD_SPEND { date date PK
               text campaign_id PK }
    LEADS { text lead_id PK
            text campaign_id FK }
    TOUCHPOINTS { text lead_id FK
                  timestamp touched_at_utc }
    ORDERS { text order_id PK
             text lead_id FK
             int order_no }
```

## Raw tables

### `ad_spend_raw.csv` (28,162 rows)

| Column | Meaning | Known issues |
|---|---|---|
| `date` | Day | Meta: DD/MM/YYYY. Google: YYYY-MM-DD. Meta rows missing for 17 to 20 February 2026 |
| `platform` | `META` or `GOOG` | None |
| `campaign_id` | Campaign | Exact duplicate rows |
| `impressions`, `clicks` | Delivery | None |
| `spend`, `currency` | Cost | The India search account is in INR |
| `platform_conversions` | Sales claimed by the platform | Not the same as customers |

### `campaigns_raw.csv` (60 rows)

`campaign_id`, `platform`, `campaign_name`, `start_date`. The name holds platform, country, type and theme, for example `META_US_SOCIAL_BROAD`. Some names are in lower case or use dashes.

### `leads_raw.csv.gz` (79,031 rows)

| Column | Meaning | Known issues |
|---|---|---|
| `lead_id` | Lead ID | Exact duplicates. IDs that start with `TEST` are internal |
| `created_at_utc` | Time of the lead | None |
| `country` | Country | Spelling variants |
| `utm_source` | Tracking source | Many spellings. `google` can be brand or other search |
| `campaign_id` | Campaign of a paid lead | Missing on 689 paid leads |

### `touchpoints_raw.csv.gz` (120,257 rows)

`lead_id`, `touched_at_utc`, `channel`, `campaign_id`. One row per contact, before and after the lead was created.

### `orders_raw.csv` (15,462 rows)

`order_id`, `lead_id`, `order_no`, `ordered_at_utc`, `lessons`, `amount_usd`. Some amounts carry a dollar sign. There are exact duplicates.

### Smaller tables

| File | Rows | Content |
|---|---:|---|
| `platform_invoices.csv` | 48 | Billed amount by month, platform and currency |
| `other_channel_costs.csv` | 48 | Content team, referral rewards and affiliate commission by month |
| `budget_plan.csv` | 48 | Planned ad spend by month and channel |
| `fx_rates.csv` | 2 | USD per unit of currency |

## Processed tables

| File | One row is | Main columns |
|---|---|---|
| `customers.csv.gz` | a customer | `channel`, `first_order_date`, `revenue_180d`, `full_180_days`, `contribution_180d` |
| `monthly_channel_country.csv` | a month, channel and country | `ad_spend_usd`, `other_cost_usd`, `leads`, `customers`, `value_180d_usd` |
| `ad_spend_daily.csv.gz` | a campaign on one day | `spend_usd`, `theme`, `source` (platform export, or filled from the invoice) |
