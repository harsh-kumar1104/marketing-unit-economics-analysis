# Findings

Every figure comes from a named query. The matching file is in [`query_results`](query_results).

## 1. Cost is rising faster than customers

| Quarter | Marketing cost | New customers | Cost per customer | Value to cost |
|---|---:|---:|---:|---:|
| 2025-Q3 | $76,371 | 1,238 | $61.7 | 3.36 |
| 2025-Q4 | $79,997 | 1,196 | $66.9 | 3.11 |
| 2026-Q1 | $100,325 | 1,368 | $73.3 | 2.86 |
| 2026-Q2 | $112,496 | 1,330 | $84.6 | 2.43 |
| 2026-Q3 | $132,334 | 1,647 | $80.3 | 2.56 |

Source: `q01`. The first and last quarter are the same season.

## 2. Channels in the third quarter of 2026

| Channel | Share of cost | Share of customers | Cost per customer | Value in 180 days | Value to cost |
|---|---:|---:|---:|---:|---:|
| Paid Social | 43.4% | 22.8% | $153.3 | $162.0 | 1.06 |
| Paid Search | 30.8% | 27.9% | $88.7 | $197.6 | 2.23 |
| Organic | 15.6% | 18.8% | $66.4 | $240.6 | 3.62 |
| Brand Search | 4.8% | 12.4% | $31.2 | $211.0 | 6.75 |
| Referral | 4.3% | 8.6% | $40.0 | $256.9 | 6.42 |
| Affiliate | 1.1% | 2.5% | $37.1 | $193.3 | 5.21 |
| Direct | 0.0% | 7.0% | $0.0 | $220.0 | |

Source: `q02`. Values differ from the figures outside India, because India has lower prices.

## 3. What each extra customer cost

| Channel | Extra cost | Extra customers | Cost of each |
|---|---:|---:|---:|
| Paid Social, US | $31,665 | 108 | $293.2 |
| Paid Search | $10,508 | 140 | $75.1 |
| Paid Social, other countries | $7,834 | 44 | $178.0 |
| Organic | $3,240 | 42 | $77.1 |
| Brand Search | $1,795 | 50 | $35.9 |
| All channels | $55,963 | 409 | $136.8 |

Source: `q07`.

## 4. The next dollar

| Channel | Exponent, season held constant | 95% interval | Average dollar | Next dollar |
|---|---:|---:|---:|---:|
| Paid Search | 0.875 | 0.82 to 0.93 | $2.35 | $2.06 |
| Brand Search | 0.223 | 0.09 to 0.35 | $7.04 | $1.57 |
| Paid Social | 0.558 | 0.51 to 0.60 | $1.02 | $0.57 |

Source: `py01`. Brand Search has the best average and a wide interval on the next dollar. It mostly catches people who already know the name, so it cannot grow much.

## 5. Payback, all countries except India

| Days since the first order | Paid Search | Paid Social | Organic |
|---|---:|---:|---:|
| 0 | -$8 | -$86 | $30 |
| 30 | $9 | -$74 | $49 |
| 90 | $73 | -$28 | $120 |
| 180 | $122 | $2 | $182 |

Source: `q06`. Value minus the cost per customer of the latest quarter.

## 6. Attribution

| Channel | Lead source | First click | Last click | Position based |
|---|---:|---:|---:|---:|
| Paid Social | 1,333 | 1,847 | 1,226 | 1,493 |
| Organic | 1,320 | 1,673 | 1,013 | 1,305 |
| Paid Search | 1,804 | 1,720 | 671 | 1,169 |
| Brand Search | 889 | 347 | 1,705 | 1,097 |
| Direct | 556 | 300 | 1,345 | 867 |

Source: `q09`. 69% of customers had more than one touch (`q11`). Only 12.7% of sales closed by brand search also started there (`q10`).

First click is the kindest rule for Paid Social. It gives the channel 39% more customers than the lead source does. If the same holds in the US, the return on the next dollar there would rise from $0.48 to about $0.67, which is still below $1.

## 7. Campaigns

Of 60 campaigns, 42 deserve to stay, 6 should be reduced, 2 should stop and 10 are too small to judge (`q13`). The two to stop are the Broad campaigns in the US and the UK. They cost $15,099 in nine months and brought 22 customers.
