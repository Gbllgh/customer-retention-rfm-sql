-- =====================================================================
-- 04 | RFM SEGMENTATION
--   Recency   = days since last purchase (relative to the day after the data ends)
--   Frequency = number of orders
--   Monetary  = total revenue
--   Scores 1–5 with NTILE (5 = best)
-- =====================================================================

CREATE TABLE retail.rfm AS
WITH ref AS (
    SELECT (MAX(order_ts)::date + 1) AS ref_date FROM retail.orders
),
base AS (
    SELECT
        o.customer_id,
        MAX(o.country)                                   AS country,
        (SELECT ref_date FROM ref) - MAX(o.order_ts)::date AS recency_days,
        COUNT(*)                                         AS frequency,
        SUM(o.order_value)                               AS monetary
    FROM retail.orders o
    GROUP BY o.customer_id
),
scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC)            AS r_score,  -- most recent -> 5
        NTILE(5) OVER (ORDER BY frequency, monetary)          AS f_score,
        NTILE(5) OVER (ORDER BY monetary)                     AS m_score
    FROM base
)
SELECT
    *,
    r_score::text || f_score::text || m_score::text AS rfm_code,
    CASE
        WHEN r_score >= 4 AND f_score >= 4                     THEN '1. Champions'
        WHEN r_score >= 3 AND f_score >= 4                     THEN '2. Loyal'
        WHEN r_score >= 4 AND f_score BETWEEN 2 AND 3          THEN '3. Potential Loyalists'
        WHEN r_score = 5  AND f_score = 1                      THEN '4. New Customers'
        WHEN r_score <= 2 AND f_score >= 4                     THEN '5. Cannot Lose Them'
        WHEN r_score <= 2 AND f_score = 3                      THEN '6. At Risk'
        WHEN r_score = 3                                       THEN '7. Need Attention'
        WHEN r_score <= 2 AND f_score <= 2                     THEN '8. Hibernating / Lost'
        ELSE                                                        '9. Others'
    END AS segment
FROM scored;

-- segment summary -----------------------------------------------------------
CREATE VIEW retail.v_rfm_segments AS
SELECT
    segment,
    COUNT(*)                                                    AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)          AS pct_customers,
    ROUND(SUM(monetary), 0)                                     AS revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
    ROUND(AVG(recency_days), 0)                                 AS avg_recency_days,
    ROUND(AVG(frequency), 1)                                    AS avg_orders,
    ROUND(AVG(monetary), 0)                                     AS avg_revenue
FROM retail.rfm
GROUP BY segment
ORDER BY segment;

SELECT * FROM retail.v_rfm_segments;
