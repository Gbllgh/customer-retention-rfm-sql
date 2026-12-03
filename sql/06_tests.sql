-- =====================================================================
-- 06 | SANITY TESTS: every row should say PASS
-- =====================================================================

WITH tests AS (
    SELECT 'month 0 retention is always 100%' AS test,
           NOT EXISTS (SELECT 1 FROM retail.v_cohort_retention
                       WHERE month_index = 0 AND retention_pct <> 100) AS ok
    UNION ALL
    SELECT 'retention never above 100%',
           NOT EXISTS (SELECT 1 FROM retail.v_cohort_retention WHERE retention_pct > 100)
    UNION ALL
    SELECT 'cohort sizes add up to total customers',
           (SELECT SUM(cohort_size) FROM retail.v_cohort_matrix)
           = (SELECT COUNT(DISTINCT customer_id) FROM retail.orders)
    UNION ALL
    SELECT 'every customer has exactly one RFM row',
           (SELECT COUNT(*) FROM retail.rfm) = (SELECT COUNT(DISTINCT customer_id) FROM retail.orders)
    UNION ALL
    SELECT 'RFM revenue = sales revenue',
           (SELECT SUM(monetary) FROM retail.rfm) = (SELECT SUM(revenue) FROM retail.sales)
    UNION ALL
    SELECT 'no cancellations or non-positive values in sales',
           NOT EXISTS (SELECT 1 FROM retail.sales
                       WHERE invoice LIKE 'C%' OR quantity <= 0 OR price <= 0)
    UNION ALL
    SELECT 'LTV never decreases over time within a cohort',
           NOT EXISTS (
               SELECT 1 FROM (
                   SELECT cumulative_ltv,
                          LAG(cumulative_ltv) OVER (PARTITION BY cohort_month ORDER BY month_index) AS prev
                   FROM retail.v_cohort_ltv) x
               WHERE cumulative_ltv < prev)
)
SELECT test, CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END AS result FROM tests;
