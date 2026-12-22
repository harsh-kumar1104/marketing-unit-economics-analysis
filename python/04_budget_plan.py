"""
04_budget_plan.py
Moves the weekly budget to where the next dollar brings back the most, within limits, using the response curves.
Method: start every cell at its lower limit, then give out $1 at a time to the cell with the highest return on the next dollar.
Projection, not a result. Run:  python python/04_budget_plan.py
"""
from pathlib import Path
import numpy as np, pandas as pd
QR = Path(__file__).resolve().parents[1] / "analysis/query_results"; c = pd.read_csv(QR / "q17_budget_cells.csv").merge(pd.read_csv(QR / "py01_response_curves.csv")[["channel", "exponent", "ci95_low", "ci95_high"]], on="channel")
S0, N0, V, B = (c[k].values.astype(float) for k in ("weekly_spend_usd", "weekly_customers", "value_180d_usd", "exponent")); total = S0.sum(); cust = lambda s, b=B: N0 * (s / S0) ** b; nxt = lambda s: V * N0 * B / S0 * (s / S0) ** (B - 1)
def plan(down, up, budget=None, floor=0.0, step=1.0):
    s, hi = S0 * (1 - down), S0 * (1 + up)
    while budget is None or s.sum() + step <= budget + 1e-6:
        m = np.where(s + step <= hi + 1e-6, nxt(s), -1); i = m.argmax()
        if m[i] <= floor: break
        s[i] += step
    return s
P = {"Today": S0, "Step 1: move up to 25%": plan(.25, .25, floor=1.0), "Step 2: move up to 50%": plan(.5, .5, floor=1.0), "Same budget as today, move up to 50%": plan(.5, .5, total), "Only cut, up to 50%": plan(.5, 0, floor=1.0)}; rows = []
for k, s in P.items(): n = cust(s); rows.append(dict(plan=k, weekly_ad_spend_usd=round(s.sum()), weekly_customers=round(n.sum(), 1), weekly_contribution_usd=round((n * V).sum()), weekly_after_ad_spend_usd=round((n * V).sum() - s.sum()), change_in_customers_per_year=round(52 * (n.sum() - N0.sum())), change_in_ad_spend_per_year_usd=round(52 * (s.sum() - total)), change_after_ad_spend_per_year_usd=round(52 * ((n * V).sum() - s.sum() - (N0 * V).sum() + total))))
r = pd.DataFrame(rows); r.to_csv(QR / "py03_budget_scenarios.csv", index=False); print(r.to_string(index=False)); s, s1 = P["Step 2: move up to 50%"], P["Step 1: move up to 25%"]
c["step_1_weekly_spend_usd"], c["step_2_weekly_spend_usd"], c["step_1_change_pct"], c["step_2_change_pct"], c["step_2_weekly_customers"], c["next_dollar_today"], c["next_dollar_after_step_2"] = s1.round(2), s.round(2), (100 * (s1 / S0 - 1)).round(1), (100 * (s / S0 - 1)).round(1), cust(s).round(3), nxt(S0).round(2), nxt(s).round(2)
c = c[["channel", "country", "exponent", "value_180d_usd", "weekly_spend_usd", "step_1_weekly_spend_usd", "step_1_change_pct", "step_2_weekly_spend_usd", "step_2_change_pct", "weekly_customers", "step_2_weekly_customers", "next_dollar_today", "next_dollar_after_step_2"]]; c.to_csv(QR / "py04_recommended_plan.csv", index=False); print(c.to_string(index=False)); print(c.groupby("channel")[["weekly_spend_usd", "step_1_weekly_spend_usd", "step_2_weekly_spend_usd"]].sum().round())
# what if the curves are wrong in the way that hurts this plan most?
e = pd.read_csv(QR / "py01_response_curves.csv").set_index("channel"); worst = np.array([e.ci95_high[x] if x == "Paid Social" else e.ci95_low[x] for x in c.channel]); half = np.array([.95 if x == "Paid Social" else e.exponent[x] * .6 for x in c.channel]); out = []
for k, b in (("Best estimate", B), ("Every curve at the unfavourable end of its interval", worst), ("Paid social close to linear, search 40% weaker", half)):
    for st, z in (("Step 1", s1), ("Step 2", s)): n = cust(z, b); out.append(dict(plan=st, case=k, change_in_customers_per_year=round(52 * (n.sum() - N0.sum())), change_in_ad_spend_per_year_usd=round(52 * (z.sum() - total)), change_after_ad_spend_per_year_usd=round(52 * ((n * V).sum() - z.sum() - (N0 * V).sum() + total))))
out = pd.DataFrame(out); out.to_csv(QR / "py05_plan_stress_test.csv", index=False); print(out.to_string(index=False))
# a test that can prove the main point: stop US paid social in half of the regions for some weeks
u = pd.read_csv(QR / "q03_paid_channels_by_country.csv"); us = u[(u.channel == "Paid Social") & (u.country == "United States")].iloc[0]; from db import query
allus = float(query("SELECT count(*) AS n FROM mart.customers WHERE quarter = '2026-Q3' AND country = 'United States'").n[0]) / (92 / 7); soc = us.customers / (92 / 7); t = []
for wk in (4, 6, 8, 12): lost = soc / 2 * wk; se = np.sqrt(allus * wk); t.append(dict(weeks=wk, us_customers_per_half=round(allus / 2 * wk), expected_loss_if_all_incremental=round(lost, 1), standard_error=round(se, 1), z=round(lost / se, 2), smallest_share_detectable_pct=round(100 * 1.96 * se / lost)))
t = pd.DataFrame(t); t.to_csv(QR / "py06_test_design.csv", index=False); print(t.to_string(index=False))
