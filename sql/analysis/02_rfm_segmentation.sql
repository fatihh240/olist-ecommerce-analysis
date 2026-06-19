-- =============================================================
-- Analysis 2: RFM Customer Segmentation
-- =============================================================
-- Business Question:
--   Segment customers by Recency, Frequency, Monetary value to
--   identify Champions, Loyal, At Risk, and Lost customers.
--
-- Method:
--   - CTE 1 (customer_metrics): Raw R/F/M per customer
--     (customer_unique_id, not customer_id).
--   - CTE 2 (rfm_scores): NTILE(5) for R and M; manual CASE
--     buckets for F because ~97% of customers have frequency=1
--     (NTILE produces meaningless ties on skewed data).
--   - Reference date = MAX(order_purchase_timestamp), not
--     CURRENT_DATE, since the dataset ends in Oct 2018.
-- =============================================================

WITH customer_metrics AS (
    SELECT
        c.customer_unique_id,
        ((SELECT MAX(order_purchase_timestamp) FROM orders)::DATE
            - MAX(o.order_purchase_timestamp)::DATE) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(oi.price) AS monetary
    FROM customers c
             INNER JOIN orders o ON c.customer_id = o.customer_id
             INNER JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_unique_id
),
     rfm_scores AS (
         SELECT
             customer_unique_id,
             recency_days,
             frequency,
             monetary,
             NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
             CASE
                 WHEN frequency = 1 THEN 1
                 WHEN frequency = 2 THEN 3
                 ELSE 5
                 END AS f_score,
             NTILE(5) OVER (ORDER BY monetary ASC) AS m_score
         FROM customer_metrics
     ),
     rfm_segmented AS (
         SELECT
             customer_unique_id,
             monetary,
             CASE
                 WHEN r_score >= 4 AND m_score >= 4 THEN 'Champions'
                 WHEN f_score >= 3 THEN 'Loyal'
                 WHEN r_score <= 2 AND m_score >= 4 THEN 'At Risk'
                 WHEN r_score <= 2 AND m_score <= 2 THEN 'Lost'
                 ELSE 'Others'
                 END AS segment
         FROM rfm_scores
     )
SELECT
    segment,
    COUNT(*) AS musteri_sayisi,
    ROUND(AVG(monetary), 2) AS ort_harcama
FROM rfm_segmented
GROUP BY segment
ORDER BY musteri_sayisi DESC;