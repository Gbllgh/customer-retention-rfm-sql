-- =====================================================================
-- 01 | LOAD raw transactions (psql script)
--   Docker: CSV mounted at /data (default). Local: -v datadir="C:/.../data/raw"
-- =====================================================================

DROP SCHEMA IF EXISTS retail CASCADE;
CREATE SCHEMA retail;

CREATE TABLE retail.raw_transactions (
    invoice      text,
    stock_code   text,
    description  text,
    quantity     text,
    invoice_date text,
    price        text,
    customer_id  text,
    country      text
);

\if :{?datadir}
\else
    \set datadir /data
\endif
\cd :datadir
\copy retail.raw_transactions FROM 'online_retail_ii.csv' WITH (FORMAT csv, HEADER true)

SELECT COUNT(*) AS raw_rows FROM retail.raw_transactions;
