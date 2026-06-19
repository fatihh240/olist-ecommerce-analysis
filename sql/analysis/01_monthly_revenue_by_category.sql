-- =============================================================
-- Analysis 1: Monthly Revenue Trend by Top 5 Categories
-- =============================================================
--   Method:
--   - CTE 1 (top_categories): Dynamically computes the top 5
--     categories by all-time revenue. Updates automatically as
--     data changes — no hard-coded category list.
--   - CTE 2 (monthly_revenue): Calculates monthly revenue per
--     category for ALL categories (no filter).
--   - Final SELECT joins the two: keeps only rows where the
--     category appears in top 5.
--
-- Output: (month, category, monthly_revenue) — long format,
--         ideal for line chart visualization.
-- =============================================================

WITH top_categories AS (
    SELECT prot.product_category_name_english AS category
    FROM order_items oi
             INNER JOIN products pr ON oi.product_id = pr.product_id
             INNER JOIN product_category_name_translation prot
                        ON pr.product_category_name = prot.product_category_name
    GROUP BY prot.product_category_name_english
    ORDER BY SUM(oi.price) DESC
    LIMIT 5
),
     monthly_revenue AS (
         SELECT
             DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS month,
             prot.product_category_name_english AS category,
             SUM(oi.price) AS monthly_revenue
         FROM orders o
                  INNER JOIN order_items oi ON o.order_id = oi.order_id
                  INNER JOIN products pr ON oi.product_id = pr.product_id
                  INNER JOIN product_category_name_translation prot
                             ON pr.product_category_name = prot.product_category_name
         WHERE pr.product_category_name IS NOT NULL
         GROUP BY
             DATE_TRUNC('month', o.order_purchase_timestamp)::DATE,
             prot.product_category_name_english
     )
SELECT
    mr.month,
    mr.category,
    mr.monthly_revenue
FROM monthly_revenue mr
         INNER JOIN top_categories tc ON mr.category = tc.category
ORDER BY mr.month, mr.category;