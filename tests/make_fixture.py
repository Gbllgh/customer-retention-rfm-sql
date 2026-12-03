"""Generate a small synthetic `online_retail_ii.csv` with the same columns and quirks as the UCI file.

Used by CI to run the whole analysis without the real dataset: cancellations (invoice prefixed
with "C" and negative quantity), non-product stock codes (POST, M), rows without customer,
exact duplicate rows and a zero-price line.

Usage: python tests/make_fixture.py data/raw/online_retail_ii.csv
"""
import sys

import numpy as np
import pandas as pd
from pathlib import Path

rng = np.random.default_rng(5); rows = []; inv = 489000
custs = list(range(12000, 12600))
first = {c: pd.Timestamp("2009-12-01") + pd.Timedelta(days=int(rng.integers(0, 600))) for c in custs}
for c in custs:
    t = first[c]
    while t < pd.Timestamp("2011-12-09"):
        inv += 1; cancel = rng.random() < 0.03
        for _ in range(int(rng.integers(1, 6))):
            code = rng.choice(["85123A", "22423", "84879", "POST", "M", "21232"])
            q = int(rng.integers(1, 24)) * (-1 if cancel else 1)
            rows.append([("C" if cancel else "") + str(inv), code, "ITEM", q, t.strftime("%Y-%m-%d %H:%M:%S"),
                         round(float(rng.uniform(0.5, 10)), 2), c, "United Kingdom"])
        t += pd.Timedelta(days=int(rng.exponential(90)) + 1)
for _ in range(300):
    rows.append([str(inv), "22423", "X", 2, "2010-05-05 10:00:00", 1.25, None, "France"])  # no customer
rows += rows[:50]  # exact duplicates
rows.append(["999999", "22423", "BAD", 3, "2011-01-01 10:00:00", 0.0, 12000, "UK"])
df = pd.DataFrame(rows, columns=["Invoice", "StockCode", "Description", "Quantity", "InvoiceDate", "Price", "Customer ID", "Country"])
df["Customer ID"] = df["Customer ID"].astype("Int64")
out = Path(sys.argv[1])
out.parent.mkdir(parents=True, exist_ok=True)
df.to_csv(out, index=False)
print(f"{len(df)} rows written to {out}")
