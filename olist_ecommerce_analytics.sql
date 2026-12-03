-- =====================================================================
-- Olist E-Commerce Business Intelligence Dashboard
-- Database : ecommerce_analytics (PostgreSQL)
-- Dataset  : Olist Brazilian E-Commerce Public Dataset (Kaggle)
-- Currency : BRL (Brazilian Real). Data is historical (2016-2018).
-- Author   : <YOUR NAME>
-- =====================================================================

-- ---------------------------------------------------------------------
-- PART A: CREATE TABLES (run BEFORE importing the CSV files)
-- ---------------------------------------------------------------------

CREATE TABLE customers (
    customer_id              VARCHAR(50) PRIMARY KEY,
    customer_unique_id       VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city            VARCHAR(100),
    customer_state           VARCHAR(5)
);

CREATE TABLE sellers (
    seller_id              VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city            VARCHAR(100),
    seller_state           VARCHAR(5)
);

CREATE TABLE category_translation (
    product_category_name         VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

CREATE TABLE products (
    product_id                 VARCHAR(50) PRIMARY KEY,
    product_category_name      VARCHAR(100),
    product_name_lenght        INT,   -- spelling "lenght" is as in the original CSV
    product_description_lenght INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE orders (
    order_id                       VARCHAR(50) PRIMARY KEY,
    customer_id                    VARCHAR(50),
    order_status                   VARCHAR(30),
    order_purchase_timestamp       TIMESTAMP,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP
);

CREATE TABLE order_items (
    order_id            VARCHAR(50),
    order_item_id       INT,
    product_id          VARCHAR(50),
    seller_id           VARCHAR(50),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE order_payments (
    order_id             VARCHAR(50),
    payment_sequential   INT,
    payment_type         VARCHAR(30),
    payment_installments INT,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- review_id is NOT unique in this dataset, so no primary key here
CREATE TABLE order_reviews (
    review_id               VARCHAR(50),
    order_id                VARCHAR(50),
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

-- Optional table (large file, not needed for the dashboard)
CREATE TABLE geolocation (
    geolocation_zip_code_prefix VARCHAR(10),
    geolocation_lat             NUMERIC(18,15),
    geolocation_lng             NUMERIC(18,15),
    geolocation_city            VARCHAR(100),
    geolocation_state           VARCHAR(5)
);

-- ---------------------------------------------------------------------
-- PART B: IMPORT CSV FILES
-- Use pgAdmin: right-click table > Import/Export Data > Import
-- Format = CSV, Header = ON, Delimiter = ",", Quote = '"', Encoding = UTF8
-- Import order: customers, sellers, category_translation, products,
--               orders, order_items, order_payments, order_reviews
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- PART C: CHECK THAT DATA LOADED
-- ---------------------------------------------------------------------

SELECT 'customers' AS table_name, COUNT(*) FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;

-- Order status check
SELECT order_status, COUNT(*)
FROM orders
GROUP BY order_status
ORDER BY COUNT(*) DESC;

-- Payment type check
SELECT payment_type, COUNT(*)
FROM order_payments
GROUP BY payment_type
ORDER BY COUNT(*) DESC;

-- ---------------------------------------------------------------------
-- PART D: FOREIGN KEYS (run AFTER import and after checking for orphans)
-- If an ALTER fails, find the orphan rows with a LEFT JOIN ... WHERE ... IS NULL
-- category_translation is not linked by FK because a few product
-- categories in products have no translation row.
-- ---------------------------------------------------------------------

ALTER TABLE orders
    ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id);

ALTER TABLE order_items
    ADD CONSTRAINT fk_items_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id);

ALTER TABLE order_items
    ADD CONSTRAINT fk_items_product
    FOREIGN KEY (product_id) REFERENCES products(product_id);

ALTER TABLE order_items
    ADD CONSTRAINT fk_items_seller
    FOREIGN KEY (seller_id) REFERENCES sellers(seller_id);

ALTER TABLE order_payments
    ADD CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id);

ALTER TABLE order_reviews
    ADD CONSTRAINT fk_reviews_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id);

-- ---------------------------------------------------------------------
-- PART E: SQL PRACTICE TASKS (14)
-- ---------------------------------------------------------------------

-- Q1. Total number of orders
SELECT COUNT(*) AS total_orders
FROM orders;

-- Q2. Total customer records and unique customers
SELECT COUNT(*)                           AS total_customer_records,
       COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;

-- Q3. Orders by order_status
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- Q4. Product sales value (price only, freight excluded)
SELECT ROUND(SUM(price), 2) AS total_product_sales_brl
FROM order_items;

-- Q5. Total freight value
SELECT ROUND(SUM(freight_value), 2) AS total_freight_brl
FROM order_items;

-- Q6. Top 10 product categories by sales value (English names)
SELECT COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
       ROUND(SUM(oi.price), 2) AS sales_value_brl
FROM order_items oi
JOIN products p              ON p.product_id = oi.product_id
LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
GROUP BY 1
ORDER BY sales_value_brl DESC
LIMIT 10;

-- Q7. Monthly order count
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS order_month,
       COUNT(*) AS order_count
FROM orders
GROUP BY 1
ORDER BY 1;

-- Q8. Most frequently used payment type (by payment rows)
SELECT payment_type, COUNT(*) AS payment_rows
FROM order_payments
GROUP BY payment_type
ORDER BY payment_rows DESC
LIMIT 1;

-- Q9. Payment value by payment type
SELECT payment_type, ROUND(SUM(payment_value), 2) AS total_payment_value_brl
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_value_brl DESC;

-- Q10. Average review score per product category
-- Reviews are first averaged per order and items are de-duplicated per
-- (order, category), so orders with many items are not counted many times.
WITH order_category AS (
    SELECT DISTINCT oi.order_id,
           COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
),
order_review AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews
    GROUP BY order_id
)
SELECT oc.category,
       ROUND(AVG(orv.score), 2) AS avg_review_score,
       COUNT(*)                 AS orders_reviewed
FROM order_category oc
JOIN order_review orv ON orv.order_id = oc.order_id
GROUP BY oc.category
ORDER BY avg_review_score DESC;

-- Q11. Customers (unique people) with more than one order
SELECT c.customer_unique_id,
       COUNT(DISTINCT o.order_id) AS order_count
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY order_count DESC;

-- Q12. Average delivery time in days (delivered orders only)
SELECT ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400)::numeric, 2)
       AS avg_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Q13. Orders delivered later than the estimated date
SELECT COUNT(*) AS late_delivered_orders
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
  AND order_delivered_customer_date > order_estimated_delivery_date;

-- Q14. Top 10 sellers by item sales value
SELECT s.seller_id, s.seller_city, s.seller_state,
       ROUND(SUM(oi.price), 2) AS sales_value_brl
FROM order_items oi
JOIN sellers s ON s.seller_id = oi.seller_id
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY sales_value_brl DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- PART F: EXTRA CHECKS (use these to verify Power BI totals)
-- ---------------------------------------------------------------------

-- Late delivery % among delivered orders
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE order_delivered_customer_date > order_estimated_delivery_date)
       / COUNT(*), 2) AS late_delivery_pct
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;

-- Average review score: late vs on-time orders
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END AS delivery_group,
       ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM orders o
JOIN order_reviews r ON r.order_id = o.order_id
WHERE o.order_delivered_customer_date IS NOT NULL
GROUP BY 1;

-- Average order value (product sales / distinct orders)
SELECT ROUND(SUM(price) / COUNT(DISTINCT order_id), 2) AS avg_order_value_brl
FROM order_items;
