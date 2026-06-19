-- =============================================================
-- Analysis 3: Cohort Retention
-- =============================================================
-- Business Question:
--   Group customers by their first-purchase month and track what
--   share returns in subsequent months. Reveals loyalty / repeat
--   behavior over time.
--
-- Method:
--   - Cohort = month of a customer's FIRST order (customer_unique_id).
--   - Retention measured by month_offset since cohort month.
--   - Uses customer_unique_id (not customer_id) — the latter is
--     per-order in Olist and would make everyone single-purchase.
-- =============================================================
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS order_month
    FROM customers c
             JOIN orders o ON c.customer_id = o.customer_id
),
     cohort AS (
         SELECT
             customer_unique_id,
             MIN(order_month) AS cohort_month
         FROM customer_orders
         GROUP BY customer_unique_id
     ),
     activity AS (
         SELECT
             co.customer_unique_id,
             ch.cohort_month,
             co.order_month,
             (EXTRACT(YEAR FROM co.order_month) - EXTRACT(YEAR FROM ch.cohort_month)) * 12
                 + (EXTRACT(MONTH FROM co.order_month) - EXTRACT(MONTH FROM ch.cohort_month))
                 AS month_offset
         FROM customer_orders co
                  JOIN cohort ch ON co.customer_unique_id = ch.customer_unique_id
     ),
     cohort_table AS (
         SELECT
             cohort_month,
             month_offset,
             COUNT(DISTINCT customer_unique_id) AS active_customers
         FROM activity
         GROUP BY cohort_month, month_offset
     )
SELECT
    cohort_month,
    month_offset,
    active_customers,
    FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_month ORDER BY month_offset) AS cohort_size,
    ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_month ORDER BY month_offset), 2) AS retention_pct
FROM cohort_table
ORDER BY cohort_month, month_offset;