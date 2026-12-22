"""
05_reconcile_pandas.py
Independent check: rebuilds spend, leads, customers, acquisition cost, 180-day value and attribution from the raw files in pandas, without any SQL table.
Run:  python python/05_reconcile_pandas.py
"""
import sys
from pathlib import Path
import numpy as np, pandas as pd
ROOT = Path(__file__).resolve().parents[1]; RAW, QR = ROOT / "data/raw", ROOT / "analysis/query_results"; rd = lambda f: pd.read_csv(RAW / f).drop_duplicates(); q = lambda f: pd.read_csv(QR / f)
C, I, L, T, O, X = (rd(f) for f in ("campaigns_raw.csv", "platform_invoices.csv", "leads_raw.csv.gz", "touchpoints_raw.csv.gz", "orders_raw.csv", "other_channel_costs.csv"))
part = C.campaign_name.str.upper().str.replace("-", "_").str.split("_", expand=True); C["ch"] = np.where(part[2] == "SOCIAL", "Paid Social", np.where(part[3].str.startswith("BRAND"), "Brand Search", "Paid Search")); C["ctry"] = part[1].map({"US": "United States", "CA": "Canada", "UK": "United Kingdom", "AU": "Australia", "IN": "India"}); C = C.set_index("campaign_id")
# spend: the invoices are the control total, so quarterly platform spend is taken straight from them
I["usd"] = I.amount * np.where(I.currency == "INR", 1 / 87, 1); I["q"] = pd.PeriodIndex(I.invoice_month, freq="M").asfreq("Q").astype(str).str.replace("Q", "-Q"); X["q"] = pd.PeriodIndex(X.month, freq="M").asfreq("Q").astype(str).str.replace("Q", "-Q")
L = L[~L.lead_id.str.startswith("TEST")].copy(); L["t"] = pd.to_datetime(L.created_at_utc); T["t"] = pd.to_datetime(T.touched_at_utc); s = L.utm_source.fillna("direct").str.strip().str.lower(); src = {"google": "Paid Search", "adwords": "Paid Search", "facebook": "Paid Social", "fb": "Paid Social", "instagram": "Paid Social", "ig": "Paid Social", "meta": "Paid Social", "organic": "Organic", "seo": "Organic", "referral": "Referral", "refer_a_friend": "Referral", "affiliate": "Affiliate", "partner": "Affiliate", "direct": "Direct", "(direct)": "Direct"}
same = T[T.campaign_id.notna()].drop_duplicates(["lead_id", "t"]).set_index(["lead_id", "t"]).campaign_id; miss = L.campaign_id.isna() & s.map(src).isin(["Paid Search", "Paid Social"]); L.loc[miss, "campaign_id"] = [same.get((a, b)) for a, b in zip(L.lead_id[miss], L.t[miss])]; L["ch"] = L.campaign_id.map(C.ch).fillna(s.map(src)); L["ctry"] = L.country.str.strip().replace({"USA": "United States", "US": "United States", "UK": "United Kingdom"})
O["usd"] = O.amount_usd.astype(str).str.replace("[$,]", "", regex=True).astype(float); O["t"] = pd.to_datetime(O.ordered_at_utc); K = L.set_index("lead_id").join(O[O.order_no == 1].set_index("lead_id").t.rename("t1"), how="inner"); O["t1"] = O.lead_id.map(K.t1); K["r180"] = O[O.t < O.t1 + pd.Timedelta(days=180)].groupby("lead_id").usd.sum(); K["full"] = K.t1 + pd.Timedelta(days=180) <= "2026-10-01"
K["q"] = K.t1.dt.year.astype(str) + "-Q" + K.t1.dt.quarter.astype(str); L["q"] = L.t.dt.year.astype(str) + "-Q" + L.t.dt.quarter.astype(str); K["mk"] = np.where(K.ctry == "India", "India", "Other"); val = K[K.full].groupby(["ch", "mk"]).r180.mean() * .35; K["v"] = [val[a] for a in zip(K.ch, K.mk)]; out = []
def add(k, a, b, tol): out.append(dict(kpi=k, sql=b, pandas=round(float(a), 3), match=abs(a - b) <= tol))
for r in q("q01_quarterly_overview.csv").itertuples(): cost = I[I.q == r.quarter].usd.sum() + X[X.q == r.quarter].amount_usd.sum(); n = (K.q == r.quarter).sum(); add(f"{r.quarter}: ad spend", I[I.q == r.quarter].usd.sum(), r.ad_spend_usd, 2); add(f"{r.quarter}: leads", (L.q == r.quarter).sum(), r.leads, 0); add(f"{r.quarter}: customers", n, r.customers, 0); add(f"{r.quarter}: cost per customer", cost / n, r.cac_usd, .051); add(f"{r.quarter}: 180-day value", K[K.q == r.quarter].v.mean(), r.value_180d_usd, .051)
for r in q("q02_channel_scorecard.csv").itertuples(): add(f"{r.channel}: Q3 2026 leads", ((L.q == "2026-Q3") & (L.ch == r.channel)).sum(), r.leads, 0); add(f"{r.channel}: Q3 2026 customers", ((K.q == "2026-Q3") & (K.ch == r.channel)).sum(), r.customers, 0); add(f"{r.channel}: value", K[(K.q == "2026-Q3") & (K.ch == r.channel)].v.mean(), r.value_180d_usd, .051)
T["chn"] = T.channel.str.replace("_", " ").str.title(); T["t1"] = T.lead_id.map(K.t1); P = T[(T.t <= T.t1) & (T.t1 >= "2025-07-01")].sort_values(["lead_id", "t", "channel"]); f, l = P.drop_duplicates("lead_id").chn.value_counts(), P.drop_duplicates("lead_id", keep="last").chn.value_counts()
for r in q("q09_attribution_models.csv").itertuples(): add(f"{r.channel}: first click", f.get(r.channel, 0), r.first_click, 0); add(f"{r.channel}: last click", l.get(r.channel, 0), r.last_click, 0)
out = pd.DataFrame(out); out.to_csv(QR / "py07_sql_vs_pandas.csv", index=False); print(f"{out.match.sum()} of {len(out)} values match")
if not out.match.all(): print(out[~out.match].to_string()); sys.exit(1)
