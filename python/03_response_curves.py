"""
03_response_curves.py
How many more leads does 1% more spend bring? log(leads) = a(country) + b x log(spend) + season, weekly data by country.
Two versions are saved on purpose. Budgets go up when demand goes up, so the simple version gives spend the credit for the season.
Standard errors are clustered by week. Run:  python python/03_response_curves.py
"""
from pathlib import Path
import numpy as np, pandas as pd, statsmodels.formula.api as smf
QR = Path(__file__).resolve().parents[1] / "analysis/query_results"
w = pd.read_csv(QR / "q16_weekly_curve_data.csv"); w = w[w.leads > 0].copy(); w["y"], w["x"] = np.log(w.leads), np.log(w.spend_usd); cells = pd.read_csv(QR / "q17_budget_cells.csv"); rows = []
for ch, g in w.groupby("channel"):
    # countries with few leads are noisy, so each country counts in proportion to its average weekly leads
    g = g.assign(wt=g.groupby("country").leads.transform("mean")); k = dict(cov_type="cluster", cov_kwds={"groups": g.week.astype("category").cat.codes}); a = smf.wls("y ~ x + C(country)", g, weights=g.wt).fit(**k); b = smf.wls("y ~ x + C(country) + C(month)", g, weights=g.wt).fit(**k); lo, hi = b.conf_int().loc["x"]
    c = cells[cells.channel == ch]; ret = (c.weekly_customers * c.value_180d_usd).sum() / c.weekly_spend_usd.sum(); rows.append(dict(channel=ch, weeks=g.week.nunique(), observations=len(g), exponent_simple=round(a.params["x"], 3), exponent=round(b.params["x"], 3), ci95_low=round(lo, 3), ci95_high=round(hi, 3), r_squared=round(b.rsquared, 3), average_return=round(ret, 2), return_on_the_next_dollar=round(ret * b.params["x"], 2), next_dollar_low=round(ret * lo, 2), next_dollar_high=round(ret * hi, 2)))
r = pd.DataFrame(rows); r.to_csv(QR / "py01_response_curves.csv", index=False); print(r.to_string(index=False))
c = cells.merge(r[["channel", "exponent", "ci95_low", "ci95_high"]], on="channel"); c["next_customer_cost_usd"] = (c.cac_usd / c.exponent).round(1); c["return_on_the_next_dollar"] = (c.value_180d_usd * c.exponent * c.weekly_customers / c.weekly_spend_usd).round(2); c["next_dollar_low"] = (c.value_180d_usd * c.ci95_low * c.weekly_customers / c.weekly_spend_usd).round(2); c["next_dollar_high"] = (c.value_180d_usd * c.ci95_high * c.weekly_customers / c.weekly_spend_usd).round(2)
c = c[["channel", "country", "weekly_spend_usd", "cac_usd", "next_customer_cost_usd", "value_180d_usd", "value_to_cac", "return_on_the_next_dollar", "next_dollar_low", "next_dollar_high"]].sort_values("return_on_the_next_dollar"); c.to_csv(QR / "py02_marginal_returns.csv", index=False); print(c.to_string(index=False))
