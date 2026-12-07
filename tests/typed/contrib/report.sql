-- Orders per customer, newest first.
CREATE TABLE customers (
  id integer PRIMARY KEY,
  name text NOT NULL,
  city text
);

INSERT INTO customers (id, name, city)
VALUES (1, 'Ada', 'London'),
       (2, 'Grace', 'New York');

WITH recent AS (
  SELECT customer_id, count(*) AS orders
    FROM orders
   WHERE ordered_on > '2026-01-01'
   GROUP BY customer_id
)
SELECT c.name,
       r.orders,
       CASE
       WHEN r.orders > 10 THEN 'regular'
       ELSE 'new'
       END AS kind
  FROM customers c
       JOIN recent r ON r.customer_id = c.id
 WHERE c.city = 'London'
   AND r.orders > 1
 ORDER BY r.orders DESC;

-- Nobody has moved here yet.
UPDATE customers
   SET city = NULL,
       name = trim(name)
 WHERE id IN (
   SELECT customer_id
     FROM orders
    WHERE total IS NULL
 );

CREATE VIEW totals AS
  SELECT c.id, sum(o.total) AS total
    FROM customers c
         LEFT JOIN orders o
             ON o.customer_id = c.id
   GROUP BY c.id
  HAVING sum(o.total) > 0;
