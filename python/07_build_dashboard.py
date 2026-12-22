"""
07_build_dashboard.py
Writes dashboards/marketing_economics_dashboard.html, a single file with monthly data, response curves and the budget plan. Run:  python python/07_build_dashboard.py
"""
from pathlib import Path
import pandas as pd
from dash_util import build, cols
from db import query
ROOT = Path(__file__).resolve().parents[1]; rd = lambda f: pd.read_csv(ROOT / "analysis/query_results" / f)
d = query("SELECT m.quarter, m.channel, m.country, round(sum(m.ad_spend_usd), 2) AS a, round(sum(m.other_cost_usd), 2) AS o, sum(m.leads) AS l, sum(m.customers) AS n, round(sum(m.customers * v.contribution_180d), 2) AS v FROM mart.monthly m JOIN mart.value_180d v ON v.channel = m.channel AND v.market = CASE WHEN m.country = 'India' THEN 'India' ELSE 'Other markets' END WHERE m.month >= date '2025-07-01' GROUP BY 1, 2, 3 ORDER BY 1, 2, 3")
qs, ch, co = sorted(d.quarter.unique()), ["Paid Social", "Paid Search", "Brand Search", "Organic", "Referral", "Affiliate", "Direct"], ["United States", "United Kingdom", "Canada", "Australia", "India"]; d["q"], d["h"], d["c"] = d.quarter.map(qs.index), d.channel.map(ch.index), d.country.map(co.index)
p, pay, at, cl, k = rd("py04_recommended_plan.csv"), rd("q06_payback_curve.csv"), rd("q09_attribution_models.csv"), rd("q08_platform_claims.csv"), rd("q13_campaign_scorecard.csv")
build(ROOT, "marketing_economics_dashboard.html", dict(d=cols(d[["q", "h", "c", "a", "o", "l", "n", "v"]]), quarters=qs, channels=ch, countries=co, cells=[dict(ch=r.channel, ct=r.country, b=r.exponent, v=r.value_180d_usd, s=r.weekly_spend_usd, n=r.weekly_customers, s1=r.step_1_weekly_spend_usd, s2=r.step_2_weekly_spend_usd) for r in p.itertuples()],
      pay={c: g.after_cac_usd.tolist() for c, g in pay.groupby("channel")}, paycac={c: float(g.cac_q3_2026_usd.iloc[0]) for c, g in pay.groupby("channel")}, attr=at[["channel", "lead_source", "first_click", "last_click", "linear", "position_based"]].values.tolist(), claims=cl[["quarter", "platform", "claimed_by_platform", "customers_in_our_records"]].values.tolist(), camps=k[["campaign_name", "channel", "country", "cost_usd", "leads", "customers", "cac_usd", "value_to_cac", "verdict"]].values.tolist()))
