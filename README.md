# 🔁 Customer Retention, RFM Segmentation & LTV in SQL

[![build & data tests](https://github.com/Gbllgh/customer-retention-rfm-sql/actions/workflows/build-and-test.yml/badge.svg)](https://github.com/Gbllgh/customer-retention-rfm-sql/actions/workflows/build-and-test.yml)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-336791)
![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)

> Cohort retention, RFM customer segmentation and lifetime value computed **entirely in PostgreSQL** from ~1 million real transactions of a UK online retailer, with an audited cleaning step and sanity tests.

![cohort heatmap](images/cohort_heatmap.png)

## 📌 Business Problem
Marketing wants to know: *Do customers come back? Which customers deserve attention right now? How much is a new customer worth after 6 or 12 months?* These three analyses answer that and guide retention campaigns and acquisition budgets.

## 📊 Data
[UCI Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii): every transaction of a UK-based online gift-ware retailer from Dec 2009 to Dec 2011 (~1.07M rows, many wholesale customers). License CC BY 4.0.

## 🧹 Cleaning (with audit trail)
`retail.cleaning_audit` records how many rows each rule removes:

| Rule | Why |
|---|---|
| Missing `Customer ID` | Can't build cohorts without a customer |
| Invoices starting with `C` | Cancellations (kept separately as a behavioural signal) |
| Non-product stock codes (`POST`, `M`, `BANK CHARGES`...) | Fees, postage and adjustments are not sales |
| Quantity or price ≤ 0 | Data errors / free samples |
| Exact duplicate lines | The two Excel sheets overlap in Dec 2010 |

| Step | Rows |
|---|---|
| Raw rows | 1,067,371 |
| Missing customer id | 243,007 |
| Cancellations | 19,494 |
| Non-product codes | 6,093 |
| Quantity or price ≤ 0 | 6,225 |
| **Clean sales rows** (after removing duplicates) | **776,577** |

Result: 5,852 customers, 36,594 orders and £17.1M revenue (Dec 2009 – Dec 2011).

## 🔍 Analyses
| Script | What it does | Key SQL |
|---|---|---|
| `03_cohort_retention.sql` | Monthly cohorts by first purchase, retention in long + matrix format, average retention curve | `DATE_TRUNC`, `AGE`, `FILTER` pivot, self-join |
| `04_rfm.sql` | Recency/Frequency/Monetary scores 1–5 and 8 actionable segments | `NTILE`, `CASE`, window shares |
| `05_ltv.sql` | Cumulative revenue per customer by cohort at 3/6/12 months | `generate_series`, `LATERAL`, running `SUM() OVER` |
| `06_tests.sql` | Sanity checks (retention ≤ 100%, totals reconcile, LTV never decreases) | `PASS/FAIL` |

## ✅ Results
**Retention**: excluding the first cohort, about **21%** of new customers buy again the month after their first purchase and **~18%** are still buying 6 and 12 months later. The curve flattens fast: whoever survives the first month tends to stay. The Dec 2009 cohort looks much better (35–50%), but it is left-censored: the data starts that month, so it contains customers who were already buying before. Comparing it to the other cohorts would be misleading.

![retention curve](images/retention_curve.png)

**RFM segments**: **Champions are 25% of customers but 70% of revenue** (15.5 orders and £8.1k each on average). On the other side, 26% of customers are hibernating/lost and bring only 3% of revenue. The urgent group is **Cannot Lose Them** (350 customers, £1.08M historic revenue, no purchase for ~11 months).

![rfm](images/rfm_segments.png)

| Segment | Suggested action |
|---|---|
| Champions | Loyalty programme, early access, referrals |
| Cannot Lose Them / At Risk | Win-back campaign with personalised offer |
| Potential Loyalists | Cross-sell, second-purchase incentive |
| Hibernating / Lost | Low-cost reactivation only |

**LTV** (average of the 2010 cohorts): a new customer generates **£448** in the first month, £713 after 3 months, £970 after 6 and **£1,463 after 12 months**, about 3.3× the first purchase. This is the ceiling for what it makes sense to spend acquiring a customer.

## 🧪 Continuous Integration
GitHub Actions ([workflow](.github/workflows/build-and-test.yml)) starts a PostgreSQL 16 service, generates a **synthetic file with the UCI schema** ([`tests/make_fixture.py`](tests/make_fixture.py): cancellations, postage lines, missing customers, duplicates, zero prices), runs the full analysis and fails if any of the 7 sanity tests returns `FAIL`. The real dataset was also rebuilt from scratch: 7/7 PASS.

## ▶️ How to Run
```bash
git clone https://github.com/Gbllgh/customer-retention-rfm-sql.git
cd customer-retention-rfm-sql
pip install -r requirements.txt
python src/convert_xlsx.py --download     # creates data/raw/online_retail_ii.csv
docker compose up -d                      # PostgreSQL 16 on port 55434, runs all scripts
docker logs -f retail_rfm                 # watch results and tests
python src/plot_results.py                # saves the charts in images/
```
Without Docker: see the comment in `build_analysis.sql`.

## 📁 Structure
```
├── .github/workflows/build-and-test.yml   # CI: Postgres service + full build on synthetic data
├── sql/
│   ├── 01_load.sql   02_clean.sql   03_cohort_retention.sql
│   └── 04_rfm.sql    05_ltv.sql     06_tests.sql
├── src/convert_xlsx.py     # downloads the UCI Excel (2 sheets) -> CSV
├── src/plot_results.py     # charts for this README
├── tests/make_fixture.py   # synthetic CSV with the UCI schema and its quirks (used by CI)
├── images/                 # charts used in this README
├── data/raw/               # online_retail_ii.csv (not versioned)
├── build_analysis.sql      # runs everything locally
├── docker-compose.yml      # PostgreSQL 16 on port 55434
└── requirements.txt        # Python helpers (pandas, matplotlib, openpyxl)
```

## 📜 Data License
[Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii), UCI Machine Learning Repository, licensed **CC BY 4.0** (Chen, D. 2012). It is not redistributed here. Code is MIT-licensed.

## 👤 Author
**Gustavo Ballogh**: [LinkedIn](https://www.linkedin.com/in/gustavo-ballogh/) · gustavoballogh@gmail.com
