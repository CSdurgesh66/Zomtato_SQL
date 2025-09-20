
use zomato_db;
SELECT * FROM customers;
SELECT * FROM restaurants;
SELECT * FROM orders;
SELECT * FROM riders;
SELECT * FROM deliveries;

/* 
Q1. write a query to find the top 5 most frequently ordered dishes by 
customer called 'Rajesh Kumar' in the last 1 year.
*/
select 
*
from 
(
SELECT 
c.customer_id,
c.customer_name,
o.order_item as dishes,
count(*) as TotalOrders,
DENSE_RANK() over(order by count(*) desc) ranking
FROM customers c join orders o
on c.customer_id=o.customer_id
where o.order_date >= DATEADD(YEAR, -1, GETDATE())
and customer_name='Rajesh Kumar'
group by c.customer_id,c.customer_name,o.order_item
)t where ranking<=5 


/* Popular Time Slots
Q2. Identify the time slots during which the most orders are placed . 
based on 2-hour interval.
*/
with cte_time_slots as (
select 
 CASE
        WHEN DATEPART(HOUR, order_time) BETWEEN 0 AND 1  THEN '00:00 - 02:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 2 AND 3  THEN '02:00 - 04:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 4 AND 5  THEN '04:00 - 06:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 6 AND 7  THEN '06:00 - 08:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 8 AND 9  THEN '08:00 - 10:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 10 AND 11 THEN '10:00 - 12:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 12 AND 13 THEN '12:00 - 14:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 14 AND 15 THEN '14:00 - 16:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 16 AND 17 THEN '16:00 - 18:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 18 AND 19 THEN '18:00 - 20:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 20 AND 21 THEN '20:00 - 22:00'
        WHEN DATEPART(HOUR, order_time) BETWEEN 22 AND 23 THEN '22:00 - 00:00'
    END as time_slot
from orders
)
select 
time_slot,
count(*) as order_count
from cte_time_slots
group by time_slot
order by order_count desc;

--or

select 
*,
cast(start_time as varchar) + ':00 - '+cast(end_time as varchar)+':00' as time_slot
from
(
select 
datepart(hour,order_time)/2 * 2 as start_time,
datepart(hour,order_time)/2 * 2  + 2 as end_time,
count(*) as total_orders
from orders
group by datepart(hour,order_time)/2 * 2,
datepart(hour,order_time)/2 * 2  + 2
)t order by total_orders desc;


/* Order value Analysis
Q3. find the average order value per customer 
who has placed more than 750 orders
*/
--select 
--c.customer_id,
--c.customer_name,
--o.order_item,
--o.order_id,
--count(*) over(partition by c.customer_id) totalOrdercountbycustomer,
--avg(total_amount) over(partition by c.customer_id ) avgorder
--from customers c join orders o
--on c.customer_id = o.customer_id
--where  count(*) over(partition by c.customer_id) > 750 -- can't use window function in where clause
--order by c.customer_id;

--or  
SELECT 
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders,
    AVG(o.total_amount) AS avg_order_value
FROM customers c
JOIN orders o 
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(o.order_id) > 750
ORDER BY c.customer_id;

/* High_ value Customer
Q4. List the customers who have spent  more than 1500 in total 
on food orders.
return customer_name, and customer_id
*/

SELECT 
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders,
    sum(o.total_amount) AS total_order_value
FROM customers c
JOIN orders o 
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
having sum(o.total_amount) >1500 

/* Orders without Delivery
Q5. write a query to find orders that were placed but not delivered.
return each restaurant name, city and number of delivered orders.
*/

select
r.restaurant_name,
r.city,
--count(delivery_status) as NotDeliveredOrders
COUNT(CASE WHEN d.delivery_status = 'Delivered' THEN 1 END) AS DeliveredOrders,
COUNT(CASE WHEN d.delivery_status != 'Delivered' THEN 1 END) AS NotDeliveredOrders
from orders o
join deliveries d
on o.order_id = d.order_id
join restaurants r
on o.restaurant_id = r.restaurant_id
--where delivery_status != 'Delivered'
group by r.restaurant_name, r.city

--
select 
* 
from orders
where order_status != 'Delivered'
--
select 
* 
from deliveries
where delivery_status != 'Delivered'

/* Restaurant Revenue Ranking
Q6. Rank Restaurants by their total revenue from the last year,
including their name,total revenue, and rank within their city.
*/
select 
r.restaurant_id,
r.restaurant_name,
r.city,
sum(total_amount) as totalRevenueByRestaurant,
DENSE_RANK() over(partition by city order by sum(total_amount) desc) ranks
from orders o
join restaurants r
on o.restaurant_id = r.restaurant_id
where o.order_date >= Dateadd(year,-1,GETDATE())
group by restaurant_name,r.restaurant_id,r.city
order by totalRevenueByRestaurant desc


/* Most Popular Dish by City
Q7. Identify the most popular dish in each city based on the number
of orders.
*/
with cte_table as (
select 
o.order_id,
r.restaurant_id,
r.city,
o.order_item
from orders o join restaurants r
on o.restaurant_id = r.restaurant_id
)
select 
* from 
(select  
city,
order_item,
count(order_item) co,
Dense_rank() over(partition by city order by count(order_item) desc) as ranks
from cte_table
group by order_item,city
)t where ranks=1

--or 
select 
* from 
( select 
r.city,
o.order_item as dish,
count(order_item) co,
Dense_rank() over(partition by city order by count(order_item) desc) as ranks
from orders o join restaurants r
on o.restaurant_id = r.restaurant_id
group by r.city,o.order_item 
)t where ranks=1


/* Customer
Q8. Find customers who haven't placed an order in 2025
but did in 2024.
*/


select distinct
customer_name
from customers c join orders o
on c.customer_id = o.customer_id
where year(o.order_date) =2024
Except
select distinct
customer_name
from customers c join orders o
on c.customer_id = o.customer_id
where year(o.order_date) =2025

-- or
select distinct
c.customer_name,
YEAR(o.order_date) order_year
from customers c join orders o
on c.customer_id = o.customer_id
where YEAR(o.order_date)=2024
and not exists (
select *
from orders o2
where o2.customer_id = c.customer_id
and year(o2.order_date)=2025
)

/* Rider Average Delivery Time
Q9. Determine each rider's average delivery time.
*/
select 
r.rider_name,
d.delivery_time,
CAST(DATEADD(SECOND, AVG(DATEDIFF(SECOND, 0, d.delivery_time)) 
                OVER (PARTITION BY r.rider_id), 0) AS TIME) AS avg_time
from riders r join deliveries d
on r.rider_id = d.rider_id

--or

SELECT 
    r.rider_name,
    CAST(
        DATEADD(
            SECOND, 
            AVG(DATEDIFF(SECOND, 0, d.delivery_time)), 
            0
        ) AS TIME
    ) AS avg_delivery_time
FROM riders r
JOIN deliveries d
    ON r.rider_id = d.rider_id
GROUP BY r.rider_name;


/* Monthly Restaurant Growth Ratio
Q10. Calculate each restaurant's growth ratio based 
on the total number of delivered orders since its joining.
*/
with MonthlyOrders as(
select 
restaurant_id,
month_year,
count(order_id) as current_month_order
from 
(
select r.restaurant_id, restaurant_name,o.order_id, r.city,order_item,o.order_date,
FORMAT(o.order_date, 'yyyy-MM') AS month_year
from orders o join restaurants r
on o.restaurant_id = r.restaurant_id
join deliveries d
on o.order_id = d.order_id
where d.delivery_status='Delivered'
)t 
group by restaurant_id, month_year
),
CumulativeOrders as (
select restaurant_id,month_year,current_month_order,
sum(current_month_order) over(partition by restaurant_id order by month_year
rows between unbounded preceding and current row) cumulative_orders   
from MonthlyOrders
)
select 
restaurant_id,
month_year,
current_month_order,
cumulative_orders,
 CAST(ROUND(
        (CAST(current_month_order AS FLOAT) / NULLIF(cumulative_orders,0)) * 100, 2
    ) AS DECIMAL(5,2)) AS growth_ratio_percent
from CumulativeOrders
