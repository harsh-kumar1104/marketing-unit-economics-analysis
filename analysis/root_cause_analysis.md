# Root cause analysis

## The question

Cost per customer rose 30% in a year. Is the market more expensive, are customers worse, or was the money put in the wrong place?

## Where the cost went

| Channel | Share of the extra cost | Share of the extra customers |
|---|---:|---:|
| Paid Social, US | 56.6% | 26.4% |
| Paid Search | 18.8% | 34.2% |
| Paid Social, other countries | 14.0% | 10.8% |
| All other channels | 10.6% | 28.6% |

Source: `q07`.

## Three explanations tested

| Explanation | Test | Verdict |
|---|---|---|
| "Clicks are more expensive for everyone" | Cost per customer in Paid Search: $94.6 a year ago, $88.7 now (`q04`) | No |
| "New customers are worth less" | Revenue in the first 60 days: $383 a year ago, $368 now. Between $368 and $394 in every quarter (`q05`) | No, a small change at most |
| "Paid Social was pushed past the point where it pays" | US cost per lead rose from $5.48 to $9.90 while cost went up 4.7 times (`q04`) | Yes |

## Why the return falls

Paid Social has an exponent of 0.56. Doubling the budget brings about 47% more leads, not 100%. The first people an ad reaches are the most interested. The next ones are less so.

A second cause sits inside the channel. In January 2026 the Broad campaigns were added. They brought the cheapest leads, and only 1.2% of those leads became customers, against 4.9% for Prospecting (`q14`).

## Five whys

1. **Why did cost per customer rise?** US Paid Social took 57% of the extra money and brought 26% of the extra customers.
2. **Why did it get so much money?** Its reports looked good: cheap leads, and 2.7 sales claimed for each customer in the records.
3. **Why did Growth trust the reports?** The company had no cost per customer of its own by channel and country.
4. **Why did Finance not stop it?** Finance looked at the average for all channels, and 2.56 is a good average.
5. **Why did the plan not stop it?** Paid Social went 54% over plan in the first quarter of 2026 and 95% by the third. Nobody had to approve it.

**Root cause:** budgets are decided on averages and platform reports, and nobody measures the next dollar.

## How sure are we?

- **Interval.** The exponent for Paid Social is between 0.51 and 0.60. At both ends the next dollar in the US returns about half of its cost.
- **Season.** The month is held constant. Without that control the exponents are 0.66 for Paid Social and 1.11 for Paid Search, which would say that Paid Search gets better with size. That is not believable.
- **Credit.** Even with first-click credit, the kindest rule for Paid Social, the next dollar in the US stays below $1 ([findings](findings.md)).
- **Time.** With 12 months in place of 180 days, Paid Social customers are worth 9.3% more and Paid Search customers 11.7% more (`q18`). The ranking stays the same.

What the data cannot show is how many of these customers would have come anyway. That needs the test described in the [recommendations](../reports/recommendations_and_impact.md).
