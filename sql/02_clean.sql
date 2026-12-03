-- =====================================================================
-- 02 | CLEAN: types + business rules, with an audit of what was removed
-- =====================================================================

CREATE TABLE retail.transactions_typed AS
SELECT
    invoice,
    UPPER(TRIM(stock_code))              AS stock_code,
    TRIM(description)                    AS description,
    quantity::int                        AS quantity,
    invoice_date::timestamp              AS invoice_ts,
    price::numeric(12,2)                 AS price,
    NULLIF(customer_id, '')::int         AS customer_id,
    country,
    invoice LIKE 'C%'                    AS is_cancellation,
    -- real products have a 5-digit code (optionally + letters); others are fees/postage/adjustments
    UPPER(TRIM(stock_code)) ~ '^[0-9]{5}[A-Z]*$' AS is_product
FROM retail.raw_transactions;

-- audit: how many rows each rule removes (shown in the README) ------------
CREATE TABLE retail.cleaning_audit AS
SELECT 'raw rows'                      AS step, COUNT(*) AS rows FROM retail.transactions_typed
UNION ALL SELECT 'missing customer id',          COUNT(*) FILTER (WHERE customer_id IS NULL)            FROM retail.transactions_typed
UNION ALL SELECT 'cancellations (invoice C...)', COUNT(*) FILTER (WHERE is_cancellation)                FROM retail.transactions_typed
UNION ALL SELECT 'non-product codes (fees, postage)', COUNT(*) FILTER (WHERE NOT is_product)            FROM retail.transactions_typed
UNION ALL SELECT 'quantity or price <= 0 (non-cancel)', COUNT(*) FILTER (WHERE NOT is_cancellation AND (quantity <= 0 OR price <= 0)) FROM retail.transactions_typed;

-- clean sales table ---------------------------------------------------------
CREATE TABLE retail.sales AS
SELECT DISTINCT                               -- the file contains exact duplicate lines
    invoice, stock_code, description, quantity, invoice_ts, price, customer_id, country,
    (quantity * price)::numeric(14,2) AS revenue
FROM retail.transactions_typed
WHERE customer_id IS NOT NULL
  AND NOT is_cancellation
  AND is_product
  AND quantity > 0
  AND price > 0;

INSERT INTO retail.cleaning_audit
SELECT 'clean sales rows (after removing duplicates)', COUNT(*) FROM retail.sales;

CREATE INDEX ON retail.sales (customer_id, invoice_ts);

-- one row per invoice (order) -------------------------------------------------
CREATE TABLE retail.orders AS
SELECT
    invoice,
    customer_id,
    MIN(invoice_ts)          AS order_ts,
    MIN(country)             AS country,
    SUM(revenue)             AS order_value,
    COUNT(*)                 AS lines
FROM retail.sales
GROUP BY invoice, customer_id;

-- cancellation rate per customer (kept as a behavioural signal) -----------------
CREATE TABLE retail.customer_cancellations AS
SELECT customer_id, COUNT(DISTINCT invoice) AS cancelled_invoices
FROM retail.transactions_typed
WHERE is_cancellation AND customer_id IS NOT NULL
GROUP BY customer_id;

SELECT * FROM retail.cleaning_audit;
