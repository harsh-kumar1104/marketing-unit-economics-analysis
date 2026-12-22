# How the synthetic data was made

Code: [`python/01_generate_dataset.py`](../python/01_generate_dataset.py). Fixed seed, so every run gives the same files.

## Principle

Every lead is simulated: which campaign brought it, what else the person clicked, whether they bought, and how often they came back. Cost per customer, payback, attribution and the response curves all come out of those records.

## Steps

1. **Budgets.** Weekly budgets for 15 combinations of channel and country follow the season, a growth path and random changes. US Paid Social grows more than six times.
2. **Leads.** Leads = level x season x (budget ^ exponent) x noise.
3. **Campaigns.** Each budget is split over campaigns that differ in lead cost and lead quality. Broad starts in January 2026 with cheap leads that rarely buy.
4. **Journeys.** Many leads had earlier touches, and most customers have later ones. Brand search and direct visits often close the journey.
5. **Customers.** The chance to buy depends on channel, country and campaign.
6. **Repeat purchases.** Packages of 4 to 20 lessons, bought again with a chance that depends on the channel.
7. **Platform claims.** Each platform counts every sale it touched, and some that it did not.
8. **Mess.** Defects common in real exports are added and counted.

June 2025 is a warm-up month. Without it, July would miss the customers who became leads in June.

## Built in, and found

| Channel | True exponent | Measured | 95% interval |
|---|---:|---:|---:|
| Paid Social | 0.55 | 0.558 | 0.51 to 0.60 |
| Brand Search | 0.35 | 0.223 | 0.09 to 0.35 |
| Paid Search | 0.80 | 0.875 | 0.82 to 0.93 |

The method is right about Paid Social, too low for Brand Search and too high for Paid Search, where the interval just misses the true value. An analyst with real data would never know this. It is the reason for moving in steps, for the stress test and for the regional test.

With the true exponents step 1 would bring about $65,000 and step 2 about $120,200, close to the projections of $66,897 and $125,677.

Because the effects were built in, finding them is not a discovery about real advertising. The value is in the method.
