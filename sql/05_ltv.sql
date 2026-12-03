-- =====================================================================
-- 05 | CUSTOMER LIFETIME VALUE BY COHORT
-- Average cumulative revenue per customer N months after first purchase.
-- Only cohorts old enough to have N months of history are included.
-- =====================================================================

CREATE VIEW retail.v_cohort_ltv AS
WITH first_purchase AS (
    SELECT customer_id, DATE_TRUNC('month', MIN(order_ts))::date AS cohort_month
    FROM retail.orders GROUP BY customer_id
),
monthly_rev AS (
    SELECT
        f.cohort_month,
        (EXTRACT(YEAR FROM AGE(DATE_TRUNC('month', o.order_ts), f.cohort_month)) * 12
         + EXTRACT(MONTH FROM AGE(DATE_TRUNC('month', o.order_ts), f.cohort_month)))::int AS month_index,
        SUM(o.order_value) AS revenue
    FROM retail.orders o
    JOIN first_purchase f USING (customer_id)
    GROUP BY 1, 2
),
sizes AS (
    SELECT cohort_month, COUNT(*) AS cohort_size FROM first_purchase GROUP BY 1
),
last_month AS (
    SELECT DATE_TRUNC('month', MAX(order_ts))::date AS m FROM retail.orders
),
grid AS (   -- every cohort x every month it could have been observed
    SELECT s.cohort_month, s.cohort_size, gs.month_index
    FROM sizes s
    CROSS JOIN last_month l
    CROSS JOIN LATERAL generate_series(
        0,
        (EXTRACT(YEAR FROM AGE(l.m, s.cohort_month)) * 12 + EXTRACT(MONTH FROM AGE(l.m, s.cohort_month)))::int
    ) AS gs(month_index)
)
SELECT
    g.cohort_month,
    g.month_index,
    g.cohort_size,
    ROUND(SUM(COALESCE(m.revenue, 0)) OVER (PARTITION BY g.cohort_month ORDER BY g.month_index)
          / g.cohort_size, 2) AS cumulative_ltv
FROM grid g
LEFT JOIN monthly_rev m USING (cohort_month, month_index);

-- LTV at 3, 6 and 12 months by cohort ------------------------------------------
CREATE VIEW retail.v_ltv_summary AS
SELECT
    cohort_month,
    MAX(cohort_size)                                      AS cohort_size,
    MAX(cumulative_ltv) FILTER (WHERE month_index = 0)    AS ltv_m0,
    MAX(cumulative_ltv) FILTER (WHERE month_index = 3)    AS ltv_m3,
    MAX(cumulative_ltv) FILTER (WHERE month_index = 6)    AS ltv_m6,
    MAX(cumulative_ltv) FILTER (WHERE month_index = 12)   AS ltv_m12
FROM retail.v_cohort_ltv
GROUP BY cohort_month
ORDER BY cohort_month;

SELECT * FROM retail.v_ltv_summary LIMIT 13;
