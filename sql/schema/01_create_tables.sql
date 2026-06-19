-- ============================================================
-- Olist E-Commerce Database Schema
-- File   : 01_create_tables.sql
-- Author : Spartacus
-- Date   : 2026-05-26
-- Tablolar FK bağımlılık sırasına göre yazıldı:
--   önce bağımsızlar → sonra orders → sonra orders'a bağlı olanlar
-- ============================================================


-- ------------------------------------------------------------
-- 1. GEOLOCATION  (FK yok)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS geolocation (
    geolocation_zip_code_prefix  VARCHAR(5)     NOT NULL,
    geolocation_lat              NUMERIC(10,7)  NOT NULL,
    geolocation_lng              NUMERIC(10,7)  NOT NULL,
    geolocation_city             TEXT           NOT NULL,
    geolocation_state            CHAR(2)        NOT NULL
);

-- ------------------------------------------------------------
-- 2. CUSTOMERS  (FK yok)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS customers (
    customer_id               VARCHAR(50)  PRIMARY KEY,
    customer_unique_id        VARCHAR(50)  NOT NULL,
    customer_zip_code_prefix  VARCHAR(5)   NOT NULL,
    customer_city             TEXT         NOT NULL,
    customer_state            CHAR(2)      NOT NULL
);

-- ------------------------------------------------------------
-- 3. SELLERS  (FK yok)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sellers (
    seller_zip_code_prefix  VARCHAR(5)  NOT NULL,
    seller_city             TEXT        NOT NULL,
    seller_state            CHAR(2)     NOT NULL,
    seller_id               VARCHAR(50) PRIMARY KEY
);

-- ------------------------------------------------------------
-- 4. PRODUCT_CATEGORY_NAME_TRANSLATION  (FK yok)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_category_name_translation (
    product_category_name_english  VARCHAR(50)  NOT NULL,
    product_category_name          VARCHAR(50)  PRIMARY KEY
);

-- ------------------------------------------------------------
-- 5. PRODUCTS  (FK → product_category_name_translation)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS products (
    product_category_name      VARCHAR(50),
    product_name_length        INTEGER,
    product_description_length INTEGER,
    product_photos_qty         INTEGER,
    product_weight_g           INTEGER,
    product_length_cm          INTEGER,
    product_height_cm          INTEGER,
    product_width_cm           INTEGER,
    product_id                 VARCHAR(50)  PRIMARY KEY,

    FOREIGN KEY (product_category_name)
        REFERENCES product_category_name_translation(product_category_name)
);

-- ------------------------------------------------------------
-- 6. ORDERS  (FK → customers)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS orders (
    customer_id                    VARCHAR(50)  NOT NULL,
    order_status                   VARCHAR(20)  NOT NULL,
    order_purchase_timestamp       TIMESTAMP,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP,
    order_id                       VARCHAR(50)  PRIMARY KEY,

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);

-- ------------------------------------------------------------
-- 7. ORDER_ITEMS  (FK → orders, products, sellers)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS order_items (
    product_id           VARCHAR(50)    NOT NULL,
    seller_id            VARCHAR(50)    NOT NULL,
    shipping_limit_date  TIMESTAMP,
    price                NUMERIC(10,2)  NOT NULL,
    freight_value        NUMERIC(10,2)  NOT NULL,
    order_id             VARCHAR(50)    NOT NULL,
    order_item_id        INTEGER        NOT NULL,

    PRIMARY KEY (order_id, order_item_id),

    FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id)
);

-- ------------------------------------------------------------
-- 8. ORDER_PAYMENTS  (FK → orders)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS order_payments (
    payment_type          VARCHAR(20)    NOT NULL,
    payment_installments  INTEGER        NOT NULL,
    payment_value         NUMERIC(10,2)  NOT NULL,
    order_id              VARCHAR(50)    NOT NULL,
    payment_sequential    INTEGER        NOT NULL,

    PRIMARY KEY (order_id, payment_sequential),

    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- ------------------------------------------------------------
-- 9. ORDER_REVIEWS  (FK → orders)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS order_reviews (
    review_score            SMALLINT     NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    review_id               VARCHAR(50)  PRIMARY KEY,
    order_id                VARCHAR(50)  NOT NULL,

    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
