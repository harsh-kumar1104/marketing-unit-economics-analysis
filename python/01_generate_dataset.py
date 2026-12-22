"""
01_generate_dataset.py
Synthetic marketing data for the unit economics case study: 1 June 2025 to 30 September 2026. June 2025 is a warm-up month, so that July already has customers from earlier leads.
No real company, ad account or customer data is used.

Paid leads follow a response curve: leads = k x season x spend^b with b below 1, so every extra dollar buys a little less.
Budgets also follow the season, which makes the curve look better than it is unless the season is held constant.

Run:  python python/01_generate_dataset.py
"""
import csv
from collections import defaultdict
from datetime import datetime, timedelta
from pathlib import Path
import numpy as np
from gen_util import Exporter
rng = np.random.default_rng(20260930); ROOT = Path(__file__).resolve().parents[1]; X = Exporter(ROOT, rng); D0, D1 = datetime(2025, 6, 1), datetime(2026, 10, 1); DAYS = (D1 - D0).days
SEASON = {1: 1.12, 2: 1.04, 3: 1.02, 4: 1.00, 5: .95, 6: .80, 7: .82, 8: 1.08, 9: 1.24, 10: 1.10, 11: .98, 12: .78}; iso = lambda t: t.strftime("%Y-%m-%d %H:%M:%S"); INR = 87.0
COUNTRY = {"US": ("United States", 262, 1.0), "CA": ("Canada", 246, .98), "UK": ("United Kingdom", 244, 1.02), "AU": ("Australia", 252, 1.0), "IN": ("India", 104, .80)}
# weekly spend at the start, growth by the end, cost per lead at the start, curve exponent
CELL = {("Paid Search", "US"): (1010, 1.65, 11.6, .80), ("Paid Search", "CA"): (250, 1.5, 11.0, .80), ("Paid Search", "UK"): (275, 1.5, 11.4, .80), ("Paid Search", "AU"): (215, 1.5, 11.5, .80), ("Paid Search", "IN"): (170, 1.4, 3.1, .80),
        ("Brand Search", "US"): (170, 1.6, 5.4, .35), ("Brand Search", "CA"): (42, 1.4, 5.0, .35), ("Brand Search", "UK"): (46, 1.4, 5.1, .35), ("Brand Search", "AU"): (36, 1.4, 5.4, .35), ("Brand Search", "IN"): (26, 1.3, 1.5, .35),
        ("Paid Social", "US"): (520, 6.4, 5.2, .55), ("Paid Social", "CA"): (145, 2.4, 5.0, .55), ("Paid Social", "UK"): (160, 2.5, 5.2, .55), ("Paid Social", "AU"): (125, 2.3, 5.4, .55), ("Paid Social", "IN"): (130, 2.0, 1.5, .55)}
FREE = {"Organic": 150, "Referral": 50, "Affiliate": 38, "Direct": 64}; CSHARE = np.array([.56, .12, .12, .09, .11]); CONV = {"Paid Search": .105, "Brand Search": .16, "Paid Social": .052, "Organic": .112, "Referral": .20, "Affiliate": .075, "Direct": .13}
RENEW = {"Paid Search": .66, "Brand Search": .68, "Paid Social": .52, "Organic": .70, "Referral": .76, "Affiliate": .56, "Direct": .68}
THEMES = {"Paid Search": [("MATH", .30, 1.05, 1.1), ("SCIENCE", .18, 1.0, 1.05), ("TESTPREP", .22, .95, 1.15), ("CODING", .14, 1.0, .9), ("GENERIC", .16, .95, .62)], "Brand Search": [("BRAND", .8, 1, 1), ("BRANDPLUS", .2, 1, .95)],
          "Paid Social": [("PROSPECTING", .34, 1.0, 1.05), ("LOOKALIKE", .26, 1.0, 1.05), ("RETARGET", .12, .75, 2.0), ("VIDEO", .14, .95, .85), ("BROAD", .14, 1.25, .30)]}
camps, by_cell = [], defaultdict(list)
for (ch, c) in CELL:
    for th, sh, eff, q in THEMES[ch]:
        pf = "META" if ch == "Paid Social" else "GOOG"; late = th == "BROAD"; k = len(camps) + 1; st = datetime(2026, 1, 12) if late else D0 - timedelta(days=int(rng.integers(30, 300))); tag = {"Paid Search": "SEARCH", "Brand Search": "SEARCH", "Paid Social": "SOCIAL"}[ch]
        camps.append(dict(id=f"C{k:03d}", pf=pf, name=f"{pf}_{c}_{tag}_{th}", st=st, ch=ch, c=c)); by_cell[(ch, c)].append((camps[-1], sh, eff, q, st))
season = lambda d: SEASON[d.month] + (SEASON[(d + timedelta(days=30)).month] - SEASON[d.month]) * (d.day - 1) / 30 * .5
growth = lambda ch, c, g, x: (1 + (g - 1) * (1 / (1 + np.exp(-11 * (x - .52))))) if (ch, c) == ("Paid Social", "US") else 1 + (g - 1) * x
DOW = {"Paid Search": [1.08, 1.08, 1.05, 1.02, .92, .86, .99], "Brand Search": [1.1, 1.08, 1.05, 1, .92, .85, 1.0], "Paid Social": [.96, .96, .98, 1, 1.02, 1.04, 1.04]}
spend_rows, leads = [], []; w0 = datetime(2025, 5, 26); daily = {}
for w in range(71):
    ws = w0 + timedelta(days=7 * w); mid = ws + timedelta(days=3); x = min(1, max(0, (mid - D0).days / DAYS)); se = season(max(D0, min(mid, D1 - timedelta(days=1)))); market = 1 + .16 * x
    for (ch, c), (s0, g, cpl, b) in CELL.items():
        s = s0 * growth(ch, c, g, x) * se ** .75 * float(rng.lognormal(0, .17)); 
        if rng.random() < .03: s *= .35                                  # budget caps and paused weeks
        L = (s0 / cpl) * market * se * (s / s0) ** b * float(rng.lognormal(0, .07)); act = [z for z in by_cell[(ch, c)] if z[4] <= ws]; sh = np.array([z[1] for z in act]); sh = sh / sh.sum(); ef = sh * np.array([z[2] for z in act]); ef = ef / ef.sum(); ql = np.array([z[3] for z in act]); base = sum(z[1] * z[3] for z in by_cell[(ch, c)] if z[0]["name"].split("_")[3] != "BROAD") / sum(z[1] for z in by_cell[(ch, c)] if z[0]["name"].split("_")[3] != "BROAD"); dw = np.array(DOW[ch])
        for i in range(7):
            d = ws + timedelta(days=i)
            if not D0 <= d < D1: continue
            for j, z in enumerate(act):
                sp = s * sh[j] * dw[i] / dw.sum() * float(rng.lognormal(0, .10)); n = rng.poisson(L * ef[j] * dw[i] / dw.sum()); clicks = max(n, int(rng.poisson(n / (.075 if ch != "Brand Search" else .16) + 1))); imp = int(clicks / (.011 if ch == "Paid Social" else .055 if ch == "Paid Search" else .21) * float(rng.lognormal(0, .12)))
                r = dict(d=d, camp=z[0], sp=sp, clicks=clicks, imp=imp, claim=0); spend_rows.append(r); daily[(d.date(), z[0]["id"])] = r
                for _ in range(n): leads.append(dict(t=d + timedelta(seconds=float(rng.uniform(0, 86399))), ch=ch, c=c, camp=z[0], q=float(ql[j] / base)))
    for ch, n0 in FREE.items():
        for i in range(7):
            d = ws + timedelta(days=i)
            if D0 <= d < D1:
                for _ in range(rng.poisson(n0 / 7 * (1 + (.30 if ch == "Organic" else .16) * x) * se)): leads.append(dict(t=d + timedelta(seconds=float(rng.uniform(0, 86399))), ch=ch, c=str(rng.choice(list(COUNTRY), p=CSHARE)), camp=None, q=1.0))
leads.sort(key=lambda l: l["t"]); pick = lambda opts: opts[int(rng.choice(len(opts), p=[o[1] for o in opts]))][0]; anyc = lambda ch, c, t: (lambda a: a[int(rng.integers(len(a)))][0])([z for z in by_cell[(ch, c)] if z[4] <= t] or by_cell[(ch, c)][:1]) if ch in THEMES else None
PRE = {"Brand Search": (.62, [("Paid Social", .36), ("Organic", .38), ("Paid Search", .26)]), "Direct": (.46, [("Paid Social", .34), ("Organic", .40), ("Referral", .26)]), "Organic": (.13, [("Paid Social", 1.0)]), "Paid Search": (.14, [("Paid Social", .45), ("Organic", .55)]), "Paid Social": (.05, [("Organic", 1.0)]), "Referral": (.06, [("Organic", 1.0)]), "Affiliate": (.08, [("Paid Social", .5), ("Organic", .5)])}
MID = [("Brand Search", .33), ("Direct", .27), ("Paid Social", .16), ("Organic", .12), ("Email", .12)]; orders, touches = [], []; comm, rewards = defaultdict(float), defaultdict(float); PK = [(4, .30, .56), (8, .38, 1.0), (12, .21, 1.42), (20, .11, 2.2)]
for i, l in enumerate(leads):
    l["id"] = f"L{i+1:06d}"; name, price, cq = COUNTRY[l["c"]]; path = [(l["t"], l["ch"], l["camp"])]; p, o = PRE[l["ch"]]
    if rng.random() < p: ch = pick(o); t = l["t"] - timedelta(days=float(rng.exponential(6)) + .1); path.insert(0, (t, ch, anyc(ch, l["c"], t)))
    win = rng.random() < CONV[l["ch"]] * cq * l["q"]; tc = l["t"] + timedelta(days=float(rng.gamma(2.2, 3.2)) + .3)
    if tc >= D1: win = False
    if rng.random() < (.62 if win else .22):
        end = tc if win else l["t"] + timedelta(days=12)
        for _ in range(int(rng.choice([1, 2, 3], p=[.6, .28, .12]))):
            t = l["t"] + (end - l["t"]) * float(rng.uniform(.05, .97)); ch = pick(MID)
            if t < D1: path.append((t, ch, anyc(ch, l["c"], t)))
    path.sort(key=lambda z: z[0]); touches += [(l["id"], *z) for z in path]
    if not win: continue
    l["won"] = tc; t, n = tc, 1; rr = RENEW[l["ch"]] + float(rng.normal(0, .12))
    while t < D1:
        les, _, f = PK[int(rng.choice(4, p=[z[1] for z in PK]))]; amt = round(price * f * float(np.clip(rng.normal(1, .14), .6, 1.5)), 2); orders.append((l["id"], n, t, les, amt))
        if n == 1 and l["ch"] == "Affiliate": comm[t.strftime("%Y-%m")] += .15 * amt
        if n == 1 and l["ch"] == "Referral": rewards[t.strftime("%Y-%m")] += 40
        if rng.random() > max(.05, rr - .05 * (n - 1)): break
        t += timedelta(days=float(les * rng.normal(5.2, .8)) + float(rng.exponential(4))); n += 1
    for ch, days, bonus in (("Paid Social", 28, .55), ("Search", 30, .08)):    # every platform claims any sale it touched, plus sales it only showed an ad to
        hit = [z for z in path if z[2] and (z[1] == "Paid Social") == (ch == "Paid Social") and (tc - z[0]).days <= days]
        if hit: k = (tc.date(), hit[-1][2]["id"]); daily.get(k, {}).__setitem__("claim", daily.get(k, {}).get("claim", 0) + 1)
        elif rng.random() < bonus * .30: cc = anyc("Paid Social" if ch == "Paid Social" else "Paid Search", l["c"], tc); k = (tc.date(), cc["id"]); daily.get(k, {}).__setitem__("claim", daily.get(k, {}).get("claim", 0) + 1)
for r in spend_rows:
    if r["camp"]["pf"] == "META" and rng.random() < .16: r["claim"] += int(rng.random() < .55)

# ---------------------------------------------------------------- exports
gap = {(datetime(2026, 2, 17) + timedelta(days=i)).date() for i in range(4)}; inv = defaultdict(float); rows = []
for r in spend_rows:
    pf, inr = r["camp"]["pf"], r["camp"]["pf"] == "GOOG" and r["camp"]["c"] == "IN"; amt = round(r["sp"] * (INR if inr else 1), 2); inv[(r["d"].strftime("%Y-%m"), pf, "INR" if inr else "USD")] += amt
    if pf == "META" and r["d"].date() in gap: X.hit("ad_spend: Meta rows missing for 17 to 20 February 2026"); continue
    if inr: X.hit("ad_spend: India search account reports in INR")
    rows.append([r["d"].strftime("%d/%m/%Y") if pf == "META" else r["d"].strftime("%Y-%m-%d"), pf, r["camp"]["id"], r["imp"], r["clicks"], f"{amt:.2f}", "INR" if inr else "USD", r["claim"]])
X.duplicate(rows, .006, "ad_spend: exact duplicate rows"); X.write("ad_spend_raw", ["date", "platform", "campaign_id", "impressions", "clicks", "spend", "currency", "platform_conversions"], rows)
X.write("campaigns_raw", ["campaign_id", "platform", "campaign_name", "start_date"], [[c["id"], c["pf"], X.variant(c["name"], {c["name"]: [c["name"].lower(), c["name"].replace("_", "-")]}, .14), c["st"].date()] for c in camps])
X.write("platform_invoices", ["invoice_month", "platform", "currency", "amount"], [[m, p, c, f"{v:.2f}"] for (m, p, c), v in sorted(inv.items())])
SRC = {"Paid Search": ["google", "Google", "adwords", "google "], "Brand Search": ["google", "Google", "google ", "adwords"], "Paid Social": ["facebook", "fb", "Facebook", "instagram", "ig", "meta"], "Organic": ["organic", "seo", "Organic"], "Referral": ["referral", "refer_a_friend"], "Affiliate": ["affiliate", "partner"], "Direct": ["direct", "(direct)", ""]}
rows = []
for l in leads:
    src = SRC[l["ch"]]; s = src[0] if rng.random() < .55 else src[int(rng.integers(len(src)))]; cid = l["camp"]["id"] if l["camp"] else ""
    if cid and X.chance(.012, "leads: campaign ID missing"): cid = ""
    rows.append([l["id"], iso(l["t"]), X.variant(COUNTRY[l["c"]][0], {"United States": ["USA", "US"], "United Kingdom": ["UK"]}, .1), s, cid])
for k in range(120): rows.append([f"TEST{k+1:04d}", iso(D0 + timedelta(days=float(rng.uniform(0, DAYS - 1)))), "India", "test", ""]); X.hit("leads: internal test leads")
X.duplicate(rows, .008, "leads: exact duplicate rows"); X.write("leads_raw", ["lead_id", "created_at_utc", "country", "utm_source", "campaign_id"], rows, gz=True)
X.write("touchpoints_raw", ["lead_id", "touched_at_utc", "channel", "campaign_id"], [[a, iso(t), X.variant(ch, {"Paid Social": ["paid_social"], "Organic": ["organic"], "Brand Search": ["brand_search"]}, .06), z["id"] if z else ""] for a, t, ch, z in touches], gz=True)
rows = [[f"O{k+1:06d}", a, n, iso(t), les, (f"${amt:,.2f}" if X.chance(.03, "orders: amount stored as text with a dollar sign") else f"{amt:.2f}")] for k, (a, n, t, les, amt) in enumerate(sorted(orders, key=lambda o: o[2]))]; X.duplicate(rows, .006, "orders: exact duplicate rows"); X.write("orders_raw", ["order_id", "lead_id", "order_no", "ordered_at_utc", "lessons", "amount_usd"], rows)
months = [f"{2025 + (5 + i) // 12}-{(5 + i) % 12 + 1:02d}" for i in range(16)]; rows = []
for i, m in enumerate(months): rows += [[m, "Organic", "Content team and tools", f"{5600 + 90 * i:.2f}"], [m, "Referral", "Rewards, $40 per new customer", f"{rewards[m]:.2f}"], [m, "Affiliate", "Commission, 15% of the first order", f"{comm[m]:.2f}"]]
X.write("other_channel_costs", ["month", "channel", "cost_type", "amount_usd"], rows)
plan = [[m, ch, f"{sum(v[0] for (a, _), v in CELL.items() if a == ch) * 4.345 * SEASON[int(m[5:])] ** .75 * (1 + g * i / 15):.0f}"] for i, m in enumerate(months) for ch, g in (("Paid Search", .55), ("Brand Search", .4), ("Paid Social", 1.1))]; X.write("budget_plan", ["month", "channel", "planned_usd"], plan)
X.write("fx_rates", ["currency", "usd_per_unit"], [["USD", 1], ["INR", round(1 / INR, 6)]]); X.save_defects()
if __name__ == "__main__":
    cust = [l for l in leads if "won" in l]; tot = defaultdict(float); [tot.__setitem__(r["camp"]["ch"], tot[r["camp"]["ch"]] + r["sp"]) for r in spend_rows]; print("leads", len(leads), "customers", len(cust), "orders", len(orders), "spend", {k: round(v) for k, v in tot.items()})
