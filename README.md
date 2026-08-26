# Northwind Traders - Enterprise BI Data Architecture & Star Schema

An end-to-end Business Intelligence Engineering project transforming a complex, messy transactional retail database (OLTP) into a high-performance, optimized analytical Star Schema (OLAP). Built with production-grade SQL data clearing layers and semantic DAX modeling for executive performance dashboards.

# Architecture & Data Pipeline
Rather than relying on resource-heavy Power Query transformations which cause critical cloud refresh lags, this project implements a **Defensive Data Engineering** layer directly inside the relational database using centralized MySQL Views. 

### Core Engineering Stages:
1. **Source Transactional Layer (OLTP):** Addressed structural flaws, empty strings, corrupt data models, and handled system binary drops (e.g., biopic/attachments) that bloat enterprise semantic layers.
2. **Defensive View Structuring (ETL):** Built optimized, custom MySQL views executing complex standard mappings, string manipulation (`TRIM`), missing data fallbacks (`COALESCE`), and high-performance flat table generation (`JOIN`).
3. **Semantic Modeling (Power BI):** Designed a seamless **Star Schema (1-to-Many Relationships)** to provide strict filtering streams and blazingly fast compute speeds.

---

#Complete Relational Database (SQL) Clearing Script

Here is the entire end-to-end production data infrastructure script compiled inside MySQL Workbench. It showcases data exploration, cleaning, fallback logging, casting for financial accuracy, and the core transactional join operation:
sql

USE northwind;

-- =========================================================================
-- STEP 1: DIMENSION LAYER (LOOKUP ARMS FOR THE STAR SCHEMA)
-- =========================================================================

-- 1️-Building the Customer Dimension View

use northwind;

create or replace view  dim_customers as
select id as customer_id,
  trim(company)as company
 ,concat(first_name," " ,last_name) as name
 ,COALESCE(business_phone, 'no number') AS business_phone
 ,coalesce(email_address, 'No Email logged') as email_address ,
 coalesce(home_phone, 'home phone is not logged' ) as home_phone ,
 coalesce(mobile_phone, 'No mobile phone logged') as mobile_phone ,
 coalesce(notes, 'No notes entered') as notes ,
 COALESCE(city, 'Unknown City') AS city,
 COALESCE(country_region, 'Unknown Country') AS country,
 COALESCE(job_title, 'Unknown job') AS job_title
from customers;

-- Validate Customer Dimension
SELECT * FROM dim_customers;


-- 2️-Building the Employee Dimension View
CREATE OR REPLACE VIEW dim_employees AS
SELECT 
     id as employee_id,
     trim(company) as company
 ,concat(first_name," " ,last_name) as name
 ,COALESCE(business_phone, 'no number') AS business_phone
 ,coalesce(email_address, 'No Email logged') as email_address ,
  coalesce(home_phone, 'home phone is not logged' ) as home_phone ,
  coalesce(mobile_phone, 'No mobile phone logged') as mobile_phone ,
  coalesce(notes, 'unknown address') as address ,
  coalesce(city, "unknown city") as city,
  coalesce(country_region, "unknown country") as country

 from employees;
 
-- Validate Employee Dimension
SELECT * FROM dim_employees;


-- 3-Building the Product Dimension View
CREATE OR REPLACE VIEW dim_products AS
SELECT 
    coalesce(id ,"0") as product_id,
    coalesce(product_code,"unknown code") as product_code,
    coalesce(trim(product_name),"unknown product") as product_name,
    coalesce(list_price,"0.00") as unit_price,
    coalesce(trim(category),"uncategory") as category,
    coalesce(discontinued,"unknown code") as discontinued
from products
     where discontinued=0;

-- Validate Product Dimension
SELECT * FROM dim_products;


-- =========================================================================
-- STEP 2: METRICS & CONTEXT COMBINATION (THE CENTRAL FACT ENGINE)
-- =========================================================================

-- 4️ - Building the Centralized Sales Fact View via Multi-Table JOIN
use northwind;
create or replace view dim_orders as
select coalesce(id,"000")as order_id,
coalesce(employee_id,"000")as employee_id,
coalesce(customer_id,"000")as customer_id, 
 coalesce(cast(order_date as date),"unknown order date") as order_date,
 coalesce(cast(shipped_date as date),"unknown shipped date") as shipped_date,
 coalesce(shipper_id,"000") as shipper_id,
 coalesce(ship_name,"unknown ship name") as ship_name,
coalesce(ship_address,"unknown ship address")as ship_address,
coalesce(ship_city,"unknown ship city")as ship_city,
 coalesce(ship_country_region,"unknown ship country")as ship_country,
 coalesce(shipping_fee,"00000")as shipping_fee,
 coalesce(payment_type,"unknown payment type")as payment_type
 
  from orders;

use northwind;

create or replace view dim_order_details as
select coalesce(id,"no id entered") as sales_id,
	coalesce(order_id,"00") as order_id,
coalesce(product_id,"00") as product_id,
	coalesce(quantity,"1") as quantity,
coalesce(unit_price,"0.00") as unit_price,
	coalesce(discount,"0.00") as discount
from order_details;
---------------------

---Drop VIEW IF EXISTS dim_orders, dim_order_details;
  create or replace view fact_sales as
SELECT

  coalesce(o.id,"000")as order_id,
 coalesce(o.employee_id,"000")as employee_id,
 coalesce(o.customer_id,"000")as customer_id, 
 coalesce(cast(o.order_date as date),"unknown order date") as order_date,
 coalesce(cast(o.shipped_date as date),"unknown shipped date") as shipped_date,
 coalesce(o.shipper_id,"000") as shipper_id,
 coalesce(o.ship_name,"unknown ship name") as ship_name,
 coalesce(o.ship_address,"unknown ship address")as ship_address,
coalesce(o.ship_city,"unknown ship city")as ship_city,
 coalesce(o.ship_country_region,"unknown ship country")as ship_country,
CAST(COALESCE(o.shipping_fee, 0.00) AS DECIMAL(19,4)) AS shipping_fee,
 coalesce(o.payment_type,"unknown payment type")as payment_type,
  coalesce(od.id,"no id entered") as sales_id,
	coalesce(od.order_id,"00") as sales_line_id,
coalesce(od.product_id,"00") as product_id,
	coalesce(od.quantity,"1") as quantity,
CAST(COALESCE(od.unit_price, 0.00) AS DECIMAL(19,4)) AS unit_price, 
    CAST(COALESCE(od.discount, 0.00) AS DECIMAL(19,4)) AS discount
    from orders as o
    join order_details as od
		on o.id=od.order_id;
	

-- =========================================================================
-- STEP 3: INFRASTRUCTURE HOUSEKEEPING & TESTING
-- =========================================================================

-- Clean up raw staging views to eliminate Nested-View performance lags
DROP VIEW IF EXISTS dim_orders, dim_order_details;

-- Final Fact Hub Integrity Check
SELECT * FROM fact_sales;
```

---

#  Modeling Layout (Star Schema)
![star schema][northwind_start_schema.png]
* *Central Fact Hub:* `fact_sales` (Aggregated transactional units, monetary casts, and foreign keys).
* **Dimension Lookup Arms:** 
  * `dim_customers` (Clean company profiling & geographic nodes).
  * `dim_employees` (Unified corporate names & active job classes).
  * `dim_products` (Active SKU logging & categorization branches).

 *Relationship Cardinality:Strict `1-to-Many (* : 1)` directional filtering streams targeting the central sales hub.

---

#Business Logic Calculations (Advanced DAX)

To provide clear, non-aggregated financial visibility for corporate reporting, the business logic metrics were custom-authored within a dedicated computation context (`_Calculations`):
![Dashboard][dashboard.png]
# 1. Total Net Sales (Absolute Cash Inflow)
dax
Total Net Sales = 
SUMX(
    'northwind fact_sales',
    'northwind fact_sales'[quantity] * 'northwind fact_sales'[unit_price] * (1 - 'northwind fact_sales'[discount]))
Validated System Output: $68.14K

#2. Total Freight Overhead
dax
Total Shipping Fees = SUM('northwind fact_sales'[shipping_fee])

Validated System Output: $2,432

#3. Total Discount Amount
  dax
Total Discount Amount = 
SUMX(
    'northwind fact_sales',
    ('northwind fact_sales'[quantity] * 'northwind fact_sales'[unit_price]) * 'northwind fact_sales'[discount])

Validated System Output: $0.00



# How to Review and Run This System
1. Download the unified schema transformation package: `northwind_star_schema.sql`.
2. Spin up your local relational database and run the script to instantiate the optimized virtual view layer.
3. Open `Northwind_Sales_Architecture.pbix` in Power BI Desktop to inspect relationships and dashboard dynamics.
