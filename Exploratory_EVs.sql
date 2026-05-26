USE PortfolioProject

SELECT TOP 10 * FROM Customer;
SELECT TOP 10 * FROM EV_Vehicle;
SELECT TOP 10 * FROM EV_Purchase;
SELECT TOP 10 * FROM Chargers;
SELECT TOP 10 * FROM FuelPrice;

/* ============================================================
EXPLORATORY ANALYSIS
Goal: Understand purchase trends, regional behaviour, 
brand preferences, and charger infrastructure.
============================================================ */

-- Monthly EV purchases (2022–2026)

SELECT
    YEAR(purchase_date) AS year,
    MONTH(purchase_date) AS month,
    FORMAT(purchase_date, 'yyyy-MM') AS year_month,
    COUNT(*) AS purchases
FROM EV_Purchase
GROUP BY
    YEAR(purchase_date),
    MONTH(purchase_date),
    FORMAT(purchase_date, 'yyyy-MM')
ORDER BY year, month;

-- Annual purchase totals & year-over-year change

WITH annual AS (
    SELECT
        YEAR(purchase_date) AS yr,
        COUNT(*) AS purchases
    FROM EV_Purchase
    GROUP BY YEAR(purchase_date)
)
SELECT
    yr,
    purchases,
    LAG(purchases) OVER (ORDER BY yr)  AS prev_year_purchases,
    purchases - LAG(purchases) OVER (ORDER BY yr) AS yoy_change,
    ROUND(
        100.0 * (purchases - LAG(purchases) OVER (ORDER BY yr))
              / NULLIF(LAG(purchases) OVER (ORDER BY yr), 0),
        1
    ) AS yoy_pct_change
FROM annual
ORDER BY yr;

-- Purchases by region 
SELECT
    purchase_region,
    COUNT(*) AS total_purchases,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM EV_Purchase
GROUP BY purchase_region
ORDER BY total_purchases DESC;

-- Top EV brands & models by purchases

SELECT
    v.brand,
    v.vehicle_model,
    v.vehicle_type,
    v.price_php,
    COUNT(p.purchase_id) AS total_purchases
FROM EV_Purchase p
JOIN EV_Vehicle  v ON p.ev_id = v.ev_id
GROUP BY v.brand, v.vehicle_model, v.vehicle_type, v.price_php
ORDER BY total_purchases DESC;

-- Purchases by vehicle type

SELECT
    v.vehicle_type,
    COUNT(p.purchase_id) AS total_purchases,
    ROUND(AVG(CAST(v.price_php AS FLOAT)), 0) AS avg_price_php,
    ROUND(100.0 * COUNT(p.purchase_id) / SUM(COUNT(p.purchase_id)) OVER (), 1) AS pct_share
FROM EV_Purchase p
JOIN EV_Vehicle  v ON p.ev_id = v.ev_id
GROUP BY v.vehicle_type
ORDER BY total_purchases DESC;

-- Customer demographics of EV buyers

SELECT
    c.age_group,
    c.vehicle_owned_before,
    COUNT(p.purchase_id) AS purchases,
    ROUND(AVG(CAST(c.monthly_income AS FLOAT)), 0) AS avg_buyer_income
FROM EV_Purchase p
JOIN Customer c ON p.customer_id = c.customer_id
GROUP BY c.age_group, c.vehicle_owned_before
ORDER BY purchases DESC;

-- Average buyer income vs average EV price per region

SELECT
    p.purchase_region,
    COUNT(p.purchase_id) AS purchases,
    ROUND(AVG(CAST(c.monthly_income AS FLOAT)), 0) AS avg_buyer_income_php,
    ROUND(AVG(CAST(v.price_php      AS FLOAT)), 0) AS avg_ev_price_php,
    ROUND(AVG(CAST(v.price_php AS FLOAT))
        / NULLIF(AVG(CAST(c.monthly_income AS FLOAT)), 0), 1) AS price_to_income_ratio
FROM EV_Purchase p
JOIN Customer c ON p.customer_id = c.customer_id
JOIN EV_Vehicle v ON p.ev_id = v.ev_id
GROUP BY p.purchase_region
ORDER BY avg_buyer_income_php DESC;

-- Charger density per region

SELECT
    ch.region,
    COUNT(*) AS total_chargers,
    SUM(CASE WHEN ch.charger_type = 'DC Fast' THEN 1 ELSE 0 END) AS dc_fast,
    SUM(CASE WHEN ch.charger_type = 'AC'      THEN 1 ELSE 0 END) AS ac_chargers,
    ROUND(100.0 * SUM(CASE WHEN ch.charger_type = 'DC Fast' THEN 1 ELSE 0 END)
        / COUNT(*), 1)                                AS pct_dc_fast
FROM Chargers ch
GROUP BY ch.region
ORDER BY total_chargers DESC;

--  Charger vs purchase gap — infrastructure readiness

SELECT
    p.purchase_region,
    COUNT(DISTINCT p.purchase_id) AS ev_purchases,
    COALESCE(c.charger_count, 0)  AS chargers_installed,
    ROUND(
        1.0 * COUNT(DISTINCT p.purchase_id)
            / NULLIF(COALESCE(c.charger_count, 0), 0),
        1
    )                             AS evs_per_charger
FROM EV_Purchase p
LEFT JOIN (
    SELECT region, COUNT(*) AS charger_count
    FROM Chargers
    GROUP BY region
) c ON c.region = p.purchase_region
GROUP BY p.purchase_region, c.charger_count
ORDER BY ev_purchases DESC;
 