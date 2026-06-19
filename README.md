# Olist Brazilian E-Commerce — SQL Analysis

An end-to-end SQL analytics project on the [Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), built in **PostgreSQL 18**. The project covers schema design, data import, and three analytical deep-dives that answer real business questions about revenue, customer value, and retention.

The focus is on production-quality SQL: deliberate schema design, common table expressions (CTEs), and window functions — not just queries that run, but queries that reflect how the data should actually be modeled and interpreted.

---

## Dataset

The Olist dataset contains ~100k orders placed on a Brazilian marketplace between September 2016 and October 2018, spread across 9 related tables (orders, customers, order items, payments, reviews, products, sellers, geolocation, and category translations).

The raw CSV files are **not included** in this repository (they are large and freely available on Kaggle). See [Reproducing the project](#reproducing-the-project) for how to load them.

---

## Tech stack

- **Database:** PostgreSQL 18
- **IDE:** DataGrip
- **Data import:** `psql` with `\COPY`
- **OS:** macOS

---

## Repository structure

```
olist-ecommerce-analysis/
├── README.md
├── .gitignore
├── sql/
│   ├── schema/
│   │   └── 01_create_tables.sql           # 9-table schema: CREATE TABLE + FK + composite PK
│   └── analysis/
│       ├── 01_monthly_revenue_by_category.sql
│       ├── 02_rfm_segmentation.sql
│       └── 03_cohort_retention.sql
└── docs/
    └── er_diagram.png                      # Entity-relationship diagram
```

---

## Database design

The schema was designed by hand rather than auto-importing the CSVs, with explicit attention to data types and integrity:

- **Foreign keys** enforce referential integrity across the order lifecycle (customers → orders → order_items → products / sellers).
- **Composite primary keys** on `order_items`, `order_payments`, and `order_reviews`, where a single column does not uniquely identify a row.
- **`geolocation`** intentionally has no primary or foreign key — zip-code prefixes repeat and do not align cleanly with the other tables — so it is supported by an index instead.
- **Data types chosen deliberately:** `VARCHAR` for zip codes (preserves leading zeros), `NUMERIC` for prices (exact precision), `TIMESTAMP` for order events, `SMALLINT` for review scores.
- The CSV source ships with a typo in a column name (`lenght`); the schema preserves it and the import uses an explicit column mapping to handle it.
- `CHECK` constraints on `order_status` were intentionally omitted to keep the schema flexible as a staging layer.

See `docs/er_diagram.png` for the full relationship diagram.

---

## Analyses

### 1. Monthly revenue by category
**Question:** How does revenue trend month over month for the top-performing product categories?

A two-CTE query that first computes the top 5 categories by total revenue, then joins that against monthly revenue aggregates. Months are bucketed with `DATE_TRUNC('month', ...)::DATE`. Demonstrates dynamic top-N selection driven by the data rather than hardcoded.

### 2. RFM customer segmentation
**Question:** Which customers are the most valuable, and which are at risk of churning?

A three-CTE chain scoring every customer on **R**ecency, **F**requency, and **M**onetary value, then bucketing them into segments (Champions, Loyal, At Risk, Lost, Others).

Key modeling decisions:
- Uses `customer_unique_id`, not `customer_id` — the latter is assigned per order in Olist and would treat every purchase as a separate customer.
- Reference date is `MAX(order_purchase_timestamp)`, not `CURRENT_DATE`, because the dataset ends in October 2018.
- `NTILE(5)` for Recency and Monetary scores; Frequency uses manual `CASE` buckets instead, because ~97% of customers have a frequency of 1 and `NTILE` produces meaningless ties on such skewed data.

### 3. Cohort retention
**Question:** Of the customers acquired in a given month, what share returns in later months?

Groups customers into acquisition cohorts by their first-purchase month and tracks retention over time. The retention rate is computed with the **`FIRST_VALUE`** window function, carrying each cohort's month-0 size across all of its rows so every row can be expressed as a percentage of the starting cohort.

Key details:
- `month_offset` is calculated as `(year_diff × 12) + month_diff` rather than subtracting dates, since date subtraction returns days, not whole months.
- Small early cohorts (late 2016, single-digit sizes) are flagged in interpretation — retention percentages on tiny cohorts are statistical noise.

**Finding:** Retention is near zero after acquisition. Combined with the RFM result, this characterizes Olist as an acquisition-driven, low-loyalty marketplace rather than a repeat-purchase business.

---

## SQL techniques demonstrated

- Multi-CTE query composition for readable, layered logic
- Window functions: `NTILE`, `FIRST_VALUE` (with awareness of default window frames)
- Date bucketing and interval arithmetic (`DATE_TRUNC`, month-offset calculation)
- Deliberate schema design: foreign keys, composite primary keys, type selection
- Reproducible data import with `\COPY` and column mapping

---

## Reproducing the project

1. Download the dataset from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and place the CSVs in a local `data/` folder.
2. Create the database and run the schema:
   ```bash
   createdb olist_db
   psql -d olist_db -f sql/schema/01_create_tables.sql
   ```
3. Import the CSVs from within `psql` using `\COPY` (one per table, respecting foreign-key dependency order).
4. Run any analysis file in DataGrip or `psql`:
   ```bash
   psql -d olist_db -f sql/analysis/03_cohort_retention.sql
   ```

---

## Possible extensions

Natural next steps for this project: delivery-delay impact on review scores, repeat-purchase behavior, and a dashboard layer (Metabase / Superset) over the analysis queries.
