# Power BI build guide

A build kit for Power BI Desktop (Windows). A finished `.pbix` file is not included. The working dashboard in this repository is [`marketing_economics_dashboard.html`](../marketing_economics_dashboard.html).

## 1. Load

Get data > Text/CSV > `data/processed/monthly_channel_country.csv`. Set `month` to Date. For campaign detail, load the daily file with Blank query > Advanced editor and change the folder path:

```powerquery
let
    Source = Csv.Document(Binary.Decompress(File.Contents("C:\marketing-unit-economics-analysis\data\processed\ad_spend_daily.csv.gz"), Compression.GZip), [Delimiter = ",", Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
    Typed = Table.TransformColumnTypes(Headers, {{"day", type date}, {"impressions", Int64.Type}, {"clicks", Int64.Type}, {"spend_usd", type number}, {"platform_conversions", Int64.Type}}, "en-US")
in
    Typed
```

## 2. Model

Create a date table and mark it as such:

```dax
Date = ADDCOLUMNS ( CALENDAR ( DATE ( 2025, 6, 1 ), DATE ( 2026, 9, 30 ) ), "Quarter", YEAR ( [Date] ) & "-Q" & QUARTER ( [Date] ) )
```

Relate `Date[Date]` to `monthly_channel_country[month]` and to `ad_spend_daily[day]`. Add the measures in [`measures.dax`](measures.dax). Leave June 2025 out with a page filter, because it is a warm-up month.

## 3. Pages

| Page | Visuals |
|---|---|
| Overview | Cards for cost, customers, Cost per Customer and Value to Cost, with Cost per Customer LY |
| Channels | Value to Cost by `channel`, matrix by `country` |
| Extra customers | Cost per Extra Customer by `channel`, third quarter of 2026 |
| Campaigns | Table of `campaign_name` with spend, from the daily file |

The response curves need a regression, so keep them in Python and Excel.

## 4. Check your build

| Measure, third quarter of 2026 | Expected |
|---|---:|
| Marketing Cost USD | $132,334 |
| New Customers | 1,647 |
| Cost per Customer | $80.3 |
| Value to Cost | 2.56 |
