"""Convert the UCI Online Retail II Excel file (2 sheets) into one CSV for PostgreSQL.

Usage:
    python src/convert_xlsx.py                       # reads data/raw/online_retail_II.xlsx
    python src/convert_xlsx.py --download            # downloads it first via ucimlrepo
"""

import argparse
from pathlib import Path

import pandas as pd

RAW = Path(__file__).resolve().parents[1] / "data" / "raw"
XLSX = RAW / "online_retail_II.xlsx"
CSV = RAW / "online_retail_ii.csv"
COLUMNS = ["Invoice", "StockCode", "Description", "Quantity", "InvoiceDate", "Price", "Customer ID", "Country"]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--download", action="store_true", help="fetch the dataset with ucimlrepo (id=502)")
    args = ap.parse_args()
    RAW.mkdir(parents=True, exist_ok=True)

    if args.download:
        from ucimlrepo import fetch_ucirepo
        df = fetch_ucirepo(id=502).data.original
    else:
        if not XLSX.exists():
            raise FileNotFoundError(f"Put online_retail_II.xlsx in {RAW} or run with --download")
        print("Reading Excel (2 sheets, ~1M rows - takes 1-3 minutes)...")
        sheets = pd.read_excel(XLSX, sheet_name=None, dtype={"Invoice": str, "StockCode": str})
        df = pd.concat(sheets.values(), ignore_index=True)

    df = df[COLUMNS]
    df["Customer ID"] = df["Customer ID"].astype("Int64")          # 13085.0 -> 13085
    df["InvoiceDate"] = pd.to_datetime(df["InvoiceDate"]).dt.strftime("%Y-%m-%d %H:%M:%S")
    df.to_csv(CSV, index=False)
    print(f"{len(df):,} rows written to {CSV}")


if __name__ == "__main__":
    main()
