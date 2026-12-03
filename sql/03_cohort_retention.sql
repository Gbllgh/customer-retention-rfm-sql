-- =====================================================================
-- 03 | COHORT RETENTION
-- Cohort = month of a customer's first purchase.
-- Month index = months between the cohort month and the purchase month.
-- =====================================================================

CREATE VIEW retail.v_cohort_activity AS
WITH first_purchase AS (
    SELECT customer_id, DATE_TRUNC('month', MIN(order_ts))::date AS cohort_month
    FROM retail.orders
    GROUP BY customer_id
),
activity AS (
    SELECT DISTINCT o.customer_id, f.cohort_month,
           DATE_TRUNC('month', o.order_ts)::date AS activity_month
    FROM retail.orders o
    JOIN first_purchase f USING (customer_id)
)
SELECT
    cohort_month,
    (EXTRACT(YEAR FROM AGE(activity_month, cohort_month)) * 12
     + EXTRACT(MONTH FROM AGE(activity_month, cohort_month)))::int AS month_index,
    COUNT(DISTINCT customer_id) AS active_customers
FROM activity
GROUP BY 1, 2;

-- long format (good for BI tools / heatmap plot) ----------------------------
CREATE VIEW retail.v_cohort_retention AS
SELECT
    a.cohort_month,
    a.month_index,
    a.active_customers,
    s.active_customers                                       AS cohort_size,
    ROUND(100.0 * a.active_customers / s.active_customers, 1) AS retention_pct
FROM retail.v_cohort_activity a
JOIN retail.v_cohort_activity s
  ON s.cohort_month = a.cohort_month AND s.month_index = 0;

-- matrix format: first 12 months side by side (classic cohort table) ----------
CREATE VIEW retail.v_cohort_matrix AS
SELECT
    cohort_month,
    MAX(cohort_size) AS cohort_size,
    MAX(retention_pct) FILTER (WHERE month_index = 1)  AS m1,
    MAX(retention_pct) FILTER (WHERE month_index = 2)  AS m2,
    MAX(retention_pct) FILTER (WHERE month_index = 3)  AS m3,
    MAX(retention_pct) FILTER (WHERE month_index = 4)  AS m4,
    MAX(retention_pct) FILTER (WHERE month_index = 5)  AS m5,
    MAX(retention_pct) FILTER (WHERE month_index = 6)  AS m6,
    MAX(retention_pct) FILTER (WHERE month_index = 9)  AS m9,
    MAX(retention_pct) FILTER (WHERE month_index = 12) AS m12
FROM retail.v_cohort_retention
GROUP BY cohort_month
ORDER BY cohort_month;

-- weighted average retention curve (all cohorts that are old enough) -----------
CREATE VIEW retail.v_retention_curve AS
SELECT
    r.month_index,
    ROUND(100.0 * SUM(r.active_customers) / SUM(r.cohort_size), 1) AS avg_retention_pct,
    COUNT(*)                                                        AS cohorts
FROM retail.v_cohort_retention r
GROUP BY r.month_index
ORDER BY r.month_index;

SELECT * FROM retail.v_retention_curve WHERE month_index <= 12;
