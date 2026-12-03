"""Read the SQL results and save the charts used in the README.

Usage:
    python src/plot_results.py      # needs the database built (see README)
"""

import os
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from sqlalchemy import create_engine

ROOT = Path(__file__).resolve().parents[1]
IMAGES = ROOT / "images"
URL = os.getenv("DATABASE_URL", "postgresql+psycopg2://postgres:postgres@localhost:55434/retail")


def main() -> None:
    IMAGES.mkdir(exist_ok=True)
    engine = create_engine(URL)

    # 1. cohort heatmap ------------------------------------------------------
    ret = pd.read_sql("SELECT cohort_month, month_index, retention_pct FROM retail.v_cohort_retention "
                      "WHERE month_index BETWEEN 1 AND 12", engine)
    matrix = ret.pivot(index="cohort_month", columns="month_index", values="retention_pct")
    matrix.index = pd.to_datetime(matrix.index).strftime("%Y-%m")
    fig, ax = plt.subplots(figsize=(11, 8))
    im = ax.imshow(matrix.values, cmap="Blues", aspect="auto")
    ax.set_xticks(range(len(matrix.columns)), labels=[f"M{c}" for c in matrix.columns])
    ax.set_yticks(range(len(matrix.index)), labels=matrix.index)
    for i in range(matrix.shape[0]):
        for j in range(matrix.shape[1]):
            v = matrix.values[i, j]
            if pd.notna(v):
                ax.text(j, i, f"{v:.0f}", ha="center", va="center", fontsize=7,
                        color="white" if v > matrix.values[~pd.isna(matrix.values)].max() * 0.6 else "black")
    ax.set_title("Monthly cohort retention (%)")
    ax.set_xlabel("Months since first purchase"); ax.set_ylabel("Cohort (first purchase month)")
    fig.colorbar(im, ax=ax, shrink=0.6)
    fig.tight_layout(); fig.savefig(IMAGES / "cohort_heatmap.png", dpi=130); plt.close(fig)

    # 2. RFM segments: share of customers vs share of revenue ----------------
    seg = pd.read_sql("SELECT segment, pct_customers, pct_revenue FROM retail.v_rfm_segments", engine)
    seg = seg.set_index("segment").sort_index(ascending=False).rename(columns={"pct_customers": "% of customers", "pct_revenue": "% of revenue"})
    ax = seg.plot.barh(figsize=(9, 5), color=["#9db4d6", "#1f4e8c"])
    ax.set_title("RFM segments: % of customers vs % of revenue"); ax.set_xlabel("%"); ax.set_ylabel("")
    plt.tight_layout(); plt.savefig(IMAGES / "rfm_segments.png", dpi=130); plt.close()

    # 3. retention curve ---------------------------------------------------------
    curve = pd.read_sql("SELECT * FROM retail.v_retention_curve WHERE month_index BETWEEN 1 AND 18", engine)
    ax = curve.plot(x="month_index", y="avg_retention_pct", marker="o", legend=False, figsize=(8, 4))
    ax.set_title("Average retention curve"); ax.set_xlabel("Months since first purchase"); ax.set_ylabel("% active")
    plt.tight_layout(); plt.savefig(IMAGES / "retention_curve.png", dpi=130); plt.close()
    print(f"Charts saved in {IMAGES}")


if __name__ == "__main__":
    main()
