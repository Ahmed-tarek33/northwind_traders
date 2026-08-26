# Northwind Traders - Enterprise BI Data Architecture & Star Schema

An end-to-end Business Intelligence Engineering project transforming a complex, messy transactional retail database (OLTP) into a high-performance, optimized analytical Star Schema (OLAP). Built with production-grade SQL data clearing layers and semantic DAX modeling for executive performance dashboards.

# Architecture & Data Pipeline
Rather than relying on resource-heavy Power Query transformations which cause critical cloud refresh lags, this project implements a **Defensive Data Engineering** layer directly inside the relational database using centralized MySQL Views. 

### Core Engineering Stages:
1. **Source Transactional Layer (OLTP):** Addressed structural flaws, empty strings, corrupt data models, and handled system binary drops (e.g., biopic/attachments) that bloat enterprise semantic layers.
2. **Defensive View Structuring (ETL):** Built optimized, custom MySQL views executing complex standard mappings, string manipulation (`TRIM`), missing data fallbacks (`COALESCE`), and high-performance flat table generation (`JOIN`).
3. **Semantic Modeling (Power BI):** Designed a seamless **Star Schema (1-to-Many Relationships)** to provide strict filtering streams and blazingly fast compute speeds.

---

# Complete Relational Database (SQL) Clearing Script

Here is the entire end-to-end production data infrastructure script compiled inside MySQL Workbench. It showcases data exploration, cleaning, fallback logging, casting for financial accuracy, and the core transactional join operation:

```sql
USE northwind;

-- =========================================================================
-- STEP 1: DIMENSION LAYER (LOOKUP ARMS FOR THE STAR SCHEMA)
-- =========================================================================

-- 1️-Building the Customer Dimension View
CREATE OR REPLACE VIEW dim_customers AS
SELECT 
  id as customer_id,
  TRIM(company) as company,
  CONCAT(first_name, ' ', last_name) as name,
  COALESCE(business_phone, 'no number') AS business_phone,
  COALESCE(email_address, 'No Email logged') as email_address,
  COALESCE(home_phone, 'home phone is not logged') as home_phone,
  COALESCE(mobile_phone, 'No mobile phone logged') as mobile_phone,
  COALESCE(notes, 'No notes entered') as notes,
  COALESCE(city, 'Unknown City') AS city,
  COALESCE(country_region, 'Unknown Country') AS country,
  COALESCE(job_title, 'Unknown job') AS job_title
FROM customers;

-- Validate Customer Dimension
SELECT * FROM dim_customers;


-- 2️-Building the Employee Dimension View
CREATE OR REPLACE VIEW dim_employees AS
SELECT 
  id as employee_id,
  TRIM(company) as company,
  CONCAT(first_name, ' ', last_name) as name,
  COALESCE(business_phone, 'no number') AS business_phone,
  COALESCE(email_address, 'No Email logged') as email_address,
  COALESCE(home_phone, 'home phone is not logged') as home_phone,
  COALESCE(mobile_phone, 'No mobile phone logged') as mobile_phone,
  COALESCE(notes, 'unknown address') as address,
  COALESCE(city, "unknown city") as city,
  COALESCE(country_region, "unknown country") as country
FROM employees;
 
-- Validate Employee Dimension
SELECT * FROM dim_employees;


-- 3-Building the Product Dimension View
CREATE OR REPLACE VIEW dim_products AS
SELECT 
  COALESCE(id, "0") as product_id,
  COALESCE(product_code, "unknown code") as product_code,
  COALESCE(TRIM(product_name), "unknown product") as product_name,
  COALESCE(list_price, "0.00") as unit_price,
  COALESCE(TRIM(category), "uncategory") as category,
  COALESCE(discontinued, "unknown code") as discontinued
FROM products
WHERE discontinued = 0;

-- Validate Product Dimension
SELECT * FROM dim_products;


-- =========================================================================
-- STEP 2: METRICS & CONTEXT COMBINATION (THE CENTRAL FACT ENGINE)
-- =========================================================================

-- 4️ - Building the Centralized Sales Fact View via Multi-Table JOIN:
CREATE OR REPLACE VIEW dim_orders AS
SELECT 
  COALESCE(id, "000") as order_id,
  COALESCE(employee_id, "000") as employee_id,
  COALESCE(customer_id, "000") as customer_id, 
  COALESCE(CAST(order_date as date), "unknown order date") as order_date,
  COALESCE(CAST(shipped_date as date), "unknown shipped date") as shipped_date,
  COALESCE(shipper_id, "000") as shipper_id,
  COALESCE(ship_name, "unknown ship name") as ship_name,
  COALESCE(ship_address, "unknown ship address") as ship_address,
  COALESCE(ship_city, "unknown ship city") as ship_city,
  COALESCE(ship_country_region, "unknown ship country") as ship_country,
  COALESCE(shipping_fee, "00000") as shipping_fee,
  COALESCE(payment_type, "unknown payment type") as payment_type
FROM orders;

CREATE OR REPLACE VIEW dim_order_details AS
SELECT 
  COALESCE(id, "no id entered") as sales_id,
  COALESCE(order_id, "00") as order_id,
  COALESCE(product_id, "00") as product_id,
  COALESCE(quantity, "1") as quantity,
  COALESCE(unit_price, "0.00") as unit_price,
  COALESCE(discount, "0.00") as discount
FROM order_details;

-- Centralized Fact Fusion
CREATE OR REPLACE VIEW fact_sales AS
SELECT
  COALESCE(o.id, "000") as order_id,
  COALESCE(o.employee_id, "000") as employee_id,
  COALESCE(o.customer_id, "000") as customer_id, 
  COALESCE(CAST(o.order_date as date), "unknown order date") as order_date,
  COALESCE(CAST(o.shipped_date as date), "unknown shipped date") as shipped_date,
  COALESCE(o.shipper_id, "000") as shipper_id,
  COALESCE(o.ship_name, "unknown ship name") as ship_name,
  COALESCE(o.ship_address, "unknown ship address") as ship_address,
  COALESCE(o.ship_city, "unknown ship city") as ship_city,
  COALESCE(o.ship_country_region, "unknown ship country") as ship_country,
  CAST(COALESCE(o.shipping_fee, 0.00) AS DECIMAL(19,4)) AS shipping_fee,
  COALESCE(o.payment_type, "unknown payment type") as payment_type,
  COALESCE(od.id, "no id entered") as sales_id,
  COALESCE(od.order_id, "00") as sales_line_id,
  COALESCE(od.product_id, "00") as product_id,
  COALESCE(od.quantity, "1") as quantity,
  CAST(COALESCE(od.unit_price, 0.00) AS DECIMAL(19,4)) AS unit_price, 
  CAST(COALESCE(od.discount, 0.00) AS DECIMAL(19,4)) AS discount
FROM orders as o
JOIN order_details as od ON o.id = od.order_id;

-- =========================================================================
-- STEP 3: INFRASTRUCTURE HOUSEKEEPING & TESTING
-- =========================================================================

-- Clean up raw staging views to eliminate Nested-View performance lags
DROP VIEW IF EXISTS dim_orders, dim_order_details;

-- Final Fact Hub Integrity Check
SELECT * FROM fact_sales;
```

---

# Modeling Layout (Star Schema)

![Star Schema Topology](images/northwind_start_schema.png)

* **Central Fact Hub:** `fact_sales` (Aggregated transactional units, monetary casts, and foreign keys).
* **Dimension Lookup Arms:** 
  * `dim_customers` (Clean company profiling & geographic nodes).
  * `dim_employees` (Unified corporate names & active job classes).
  * `dim_products` (Active SKU logging & categorization branches).

*Relationship Cardinality:* Strict `1-to-Many (* : 1)` directional filtering streams targeting the central sales hub.

---

# Business Logic Calculations (Advanced DAX)

To provide clear, non-aggregated financial visibility for corporate reporting, the business logic metrics were custom-authored within a dedicated computation context (`_Calculations`):

![Executive Analytics Dashboard](images/dashboard.png)

### 1. Total Net Sales (Absolute Cash Inflow)
```dax
Total Net Sales = 
SUMX(
    'northwind fact_sales',
    'northwind fact_sales'[quantity] * 'northwind fact_sales'[unit_price] * (1 - 'northwind fact_sales'[discount])
)
```
*Validated System Output: $68.14K*

### 2. Total Freight Overhead
```dax
Total Shipping Fees = SUM('northwind fact_sales'[shipping_fee])
```
*Validated System Output: $2,432.00*

### 3. Total Discount Amount
```dax
Total Discount Amount = 
SUMX(
    'northwind fact_sales',
    ('northwind fact_sales'[quantity] * 'northwind fact_sales'[unit_price]) * 'northwind fact_sales'[discount]
)
```
*Validated System Output: $0.00*
