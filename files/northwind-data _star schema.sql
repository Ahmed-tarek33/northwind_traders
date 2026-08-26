use northwind;
create or replace view  dim_customers as
select id as customer_id,
trim(company)as company
,concat(first_name," " ,last_name) as name
,COALESCE(business_phone, 'no number') AS business_phone
, coalesce(email_address, 'No Email logged') as email_address ,
 coalesce(home_phone, 'home phone is not logged' ) as home_phone ,
 coalesce(mobile_phone, 'No mobile phone logged') as mobile_phone ,
 coalesce(notes, 'No notes entered') as notes ,
COALESCE(city, 'Unknown City') AS city,
COALESCE(country_region, 'Unknown Country') AS country,
COALESCE(job_title, 'Unknown job') AS job_title
from customers;
#finished the firt table 

select*
from dim_customers;
# dim_customers is the new name 

#employee tables turn to get formated 
select*
from employees;

use northwind;
create or replace view dim_employees as
select id as employee_id,
trim(company) as company
,concat(first_name," " ,last_name) as name
,COALESCE(business_phone, 'no number') AS business_phone
, coalesce(email_address, 'No Email logged') as email_address ,
 coalesce(home_phone, 'home phone is not logged' ) as home_phone ,
 coalesce(mobile_phone, 'No mobile phone logged') as mobile_phone ,
 coalesce(notes, 'unknown address') as address ,
 coalesce(city, "unknown city") as city,
 coalesce(country_region, "unknown country") as country

 from employees;
 
 select*
 from dim_employees;
 #employee table is done
 
select *
from orders;
#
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
  


  select*
  from dim_orders;
#time to dive in order details
select *
from order_details;

use northwind;

create or replace view dim_order_details as
select coalesce(id,"no id entered") as sales_id,
	coalesce(order_id,"00") as order_id,
coalesce(product_id,"00") as product_id,
	coalesce(quantity,"1") as quantity,
coalesce(unit_price,"0.00") as unit_price,
	coalesce(discount,"0.00") as discount
from order_details;

select*
from products;

use northwind;
create or replace view dim_products as
select coalesce(id ,"0") as product_id,
coalesce(product_code,"unknown code") as product_code,
coalesce(trim(product_name),"unknown product") as product_name,
coalesce(list_price,"0.00") as unit_price,
coalesce(trim(category),"uncategory") as category,
coalesce(discontinued,"unknown code") as discontinued
from products
where discontinued=0;

select*
from dim_products;
# we must create fact table so we will drop the last two views for the orders
use northwind;
  DROP VIEW IF EXISTS dim_orders, dim_order_details;
  create or replace view fact_sales as
  select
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
	
    select*
    from fact_sales
	
    