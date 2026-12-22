# Recommendations and expected impact

Observed results are in [findings](../analysis/findings.md). Everything about the future on this page is a projection.

## 1. Move the budget, step 1

**Why.** The next dollar returns $1.76 to $2.46 in Paid Search and $0.48 to $1.01 in Paid Social.
**How.** Move every budget by up to 25%, and stop where the next dollar returns less than $1.

| Per week | Today | Step 1 | Step 2 |
|---|---:|---:|---:|
| Paid Search | $3,096 | $3,868 | $4,642 |
| Brand Search | $487 | $607 | $719 |
| Paid Social | $4,375 | $3,352 | $2,366 |
| **Total** | **$7,958** | **$7,828** | **$7,727** |

**Risk.** Paid Search may run out of good search terms. Raise it in three parts, two weeks apart, and stop if cost per customer goes above $107 in the US.

## 2. Stop the Broad campaigns in the US and the UK

**Why.** $15,099 in nine months for 22 customers. The value for each dollar is $0.27 and $0.32.
**Watch.** The other three Broad campaigns are too small to judge. Give them a fixed budget of three months and decide then.

## 3. Test before step 2

**Why.** No report can show how many Paid Social customers would have come anyway.
**How.** Split the US into two similar halves. Switch Paid Social off in one half for 8 weeks and compare new customers from all channels.

| Weeks | Customers per half | Expected loss if every customer is real | Signal to noise |
|---|---:|---:|---:|
| 4 | 133 | 30 | 1.8 |
| 6 | 200 | 45 | 2.2 |
| 8 | 267 | 59 | 2.6 |
| 12 | 400 | 89 | 3.2 |

Four weeks is too short to see a difference. Eight weeks is the shortest test worth running (`py06`).

**Decide.** If the loss is close to 59 customers, the lead source count is right and step 2 goes ahead as planned. If the loss is much smaller, cut deeper. If it is much larger, Paid Social helps other channels, and step 2 stops.

## 4. Approve budgets on the next dollar

**How.** Finance and Growth review the planner every month. A channel that goes more than 10% over plan needs approval, with its return on the next dollar in the request.

## 5. One number for cost per customer

**How.** Use the company's own records. Keep platform reports for daily bidding only.

## Expected impact in one year

| | Conservative | Base | Stretch |
|---|---:|---:|---:|
| Plan | Step 1 | Step 1 | Step 2 |
| Curves | Much worse than measured | Best estimate | Best estimate |
| Change in ad spend | -$6,789 | -$6,789 | -$12,019 |
| Change in new customers | +5 | +293 | +551 |
| **Change in contribution after ad spend** | **+$10,148** | **+$66,897** | **+$125,677** |

With every curve at the unfavourable end of its interval, step 1 still brings $53,799 and step 2 $100,045 (`py05`). In the conservative case Paid Social is almost linear (exponent 0.95) and both search channels are 40% weaker than measured.

**What has to be true**

- The relation between budget and leads stays as it was in the last 16 months.
- Sales can answer about 7% more customers' worth of leads without getting slower.
- The platform keeps 35% of revenue after tutor pay (assumption).

## Monitoring

| Signal | Check | Act when |
|---|---|---|
| Cost per customer by channel and country | Weekly | 15% above the plan for 3 weeks |
| Return on the next dollar | Monthly, curves measured again | Below $1 |
| Spend against plan | Weekly | More than 10% over |
| Spend against platform invoices | Monthly | Any gap above $1 |
| Revenue in the first 60 days | Monthly by channel | Below $350 |
