# Business requirements document

**Project:** Marketing unit economics and budget allocation
**Sponsor:** Head of Growth and Head of Finance (illustrative)
**Scope:** All channels in five countries, July 2025 to September 2026

## 1. Problem statement

Marketing cost is growing faster than new customers. Growth and Finance use different numbers, and both can defend them.

| Belief | If true, the decision is | Who holds it |
|---|---|---|
| "Every dollar brings back $2.56, so spend more" | Raise the budget | Growth |
| "New customers are worth less" | Change targeting | Finance |
| "Brand search is the best channel" | Move budget to brand | Agency |
| "Meta reports great results" | Keep scaling Paid Social | Agency |

## 2. Stakeholders

| Stakeholder | Interest | Decision they own |
|---|---|---|
| Head of Growth | Volume and efficiency | Channel budgets |
| Head of Finance | Payback, control | Approval limits |
| Channel managers | Fair measurement | Campaigns |
| Content team | Credit for organic work | Topics |
| Data team | One definition | Metric owner |

## 3. Objectives

| ID | Objective | Done when |
|---|---|---|
| O1 | One cost per customer | Spend agrees with the invoices in every month |
| O2 | A fair value per customer | Fixed 180-day window, complete customers only |
| O3 | Compare attribution rules | Same customers under five rules, totals agree |
| O4 | Measure the return on the next dollar | Curve per channel with an interval |
| O5 | A budget plan | Works in Excel, limits and risks stated |

## 4. Business requirements

| ID | Requirement | Priority |
|---|---|---|
| BR1 | Include content, rewards and commission in the cost | Must |
| BR2 | Never use sales reported by a platform as customers | Must |
| BR3 | Only judge a campaign with enough data | Must |
| BR4 | Budget changes in steps, with a test | Must |
| BR5 | Finance can change every assumption | Must |

## 5. Functional and analytical requirements

| ID | Requirement | Delivered in |
|---|---|---|
| FR1 | Convert currencies and two date formats | `sql/02_cleaning.sql` |
| FR2 | Repair missing days from the invoices | `sql/02_cleaning.sql`, check 2 |
| FR3 | Planner with own scenario | Excel, Budget Planner |
| FR4 | Filter by quarter and country | HTML dashboard, Excel Channel Scorecard |
| AR1 | Hold the season constant when measuring a curve | `python/03_response_curves.py` |
| AR2 | Test the plan with worse curves | `py05` |
| AR3 | Check the size of the test before running it | `py06` |

## 6. KPI definitions

| KPI | Definition |
|---|---|
| Marketing cost | Ad spend, content team, referral rewards and affiliate commission |
| New customer | First order in the period, counted for the channel that created the lead |
| Cost per customer | Marketing cost divided by new customers |
| Value in 180 days | 35% of the revenue in the first 180 days after the first order |
| Value to cost | Value in 180 days divided by cost per customer. Above 1 is paid back in 180 days |
| Return on the next dollar | Average return x curve exponent |
| Exponent | How many percent more leads a 1% bigger budget brings |

## 7. Acceptance

All validation checks pass, SQL and pandas agree, the planner in Excel gives the same result as the Python plan, and the plan stays positive in the worst case tested.

## 8. Out of scope

Creative quality, bidding settings, brand value, and the time that sales needs to answer a lead.
