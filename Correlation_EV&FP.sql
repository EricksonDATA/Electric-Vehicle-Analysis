USE PortfolioProject

/* ============================================================
   FUEL PRICE vs EV PURCHASE CORRELATION
   Goal: Quantify how gasoline price spikes drive EV adoption,
         both nationally and at the regional level.
   ============================================================ */
 
-- Monthly fuel price (NCR) with purchase volume 
-- Quick sanity visual: do spikes align with surges?
SELECT
    FORMAT(f.date, 'yyyy-MM')           AS yr_month,
    ROUND(AVG(f.gasoline_price_per_liter), 2) AS avg_national_fuel_price,
    COUNT(p.purchase_id)                AS ev_purchases
FROM FuelPrice f
LEFT JOIN EV_Purchase p
       ON p.purchase_region = f.region
      AND YEAR(p.purchase_date)  = YEAR(f.date)
      AND MONTH(p.purchase_date) = MONTH(f.date)
GROUP BY FORMAT(f.date, 'yyyy-MM')
ORDER BY yr_month;
 
 
-- Label price periods: normal / spike1 / spike2 
-- Spike 1 = Russia-Ukraine  (Mar–Aug 2022)
-- Spike 2 = Middle-East     (Oct 2023–Feb 2024)
WITH labelled AS (
    SELECT
        p.purchase_id,
        p.purchase_date,
        p.purchase_region,
        p.ev_id,
        f.gasoline_price_per_liter,
        CASE
            WHEN p.purchase_date BETWEEN '2022-03-01' AND '2022-08-31'
                THEN 'Spike 1 (Russia-Ukraine)'
            WHEN p.purchase_date BETWEEN '2023-10-01' AND '2024-02-28'
                THEN 'Spike 2 (Middle-East)'
            ELSE 'Normal period'
        END AS price_period
    FROM EV_Purchase p
    JOIN FuelPrice   f
      ON f.region = p.purchase_region
     AND YEAR(f.date)  = YEAR(p.purchase_date)
     AND MONTH(f.date) = MONTH(p.purchase_date)
)
SELECT
    price_period,
    COUNT(*)                                       AS total_purchases,
    ROUND(AVG(gasoline_price_per_liter), 2)        AS avg_fuel_price_php,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_all_purchases
FROM labelled
GROUP BY price_period
ORDER BY avg_fuel_price_php DESC;
 
 
-- Monthly purchase rate per region during spikes 
SELECT
    p.purchase_region,
    CASE
        WHEN p.purchase_date BETWEEN '2022-03-01' AND '2022-08-31'
            THEN 'Spike 1'
        WHEN p.purchase_date BETWEEN '2023-10-01' AND '2024-02-28'
            THEN 'Spike 2'
        ELSE 'Normal'
    END                          AS price_period,
    COUNT(p.purchase_id)         AS purchases,
    ROUND(AVG(f.gasoline_price_per_liter), 2) AS avg_fuel_price
FROM EV_Purchase p
JOIN FuelPrice   f
  ON f.region = p.purchase_region
 AND YEAR(f.date)  = YEAR(p.purchase_date)
 AND MONTH(f.date) = MONTH(p.purchase_date)
GROUP BY
    p.purchase_region,
    CASE
        WHEN p.purchase_date BETWEEN '2022-03-01' AND '2022-08-31'
            THEN 'Spike 1'
        WHEN p.purchase_date BETWEEN '2023-10-01' AND '2024-02-28'
            THEN 'Spike 2'
        ELSE 'Normal'
    END
ORDER BY p.purchase_region, avg_fuel_price DESC;
 
 
-- Pearson-style correlation proxy 
-- Monthly (avg fuel price, purchase count) by region
-- Uses the formula: corr = COV(x,y) / (STDEV(x)*STDEV(y))
WITH monthly_summary AS (
    SELECT
        p.purchase_region                          AS region,
        FORMAT(p.purchase_date, 'yyyy-MM')         AS yr_month,
        COUNT(p.purchase_id)                       AS purchases,
        AVG(f.gasoline_price_per_liter)            AS avg_fuel
    FROM EV_Purchase p
    JOIN FuelPrice   f
      ON f.region = p.purchase_region
     AND YEAR(f.date)  = YEAR(p.purchase_date)
     AND MONTH(f.date) = MONTH(p.purchase_date)
    GROUP BY p.purchase_region, FORMAT(p.purchase_date, 'yyyy-MM')
),
stats AS (
    SELECT
        region,
        AVG(CAST(purchases AS FLOAT))  AS mean_pur,
        AVG(avg_fuel)                  AS mean_fuel,
        STDEV(CAST(purchases AS FLOAT)) AS sd_pur,
        STDEV(avg_fuel)                AS sd_fuel
    FROM monthly_summary
    GROUP BY region
),
corr_parts AS (
    SELECT
        m.region,
        SUM((CAST(m.purchases AS FLOAT) - s.mean_pur) * (m.avg_fuel - s.mean_fuel)) AS cov_num,
        COUNT(*) - 1                                                                  AS n_minus1,
        s.sd_pur,
        s.sd_fuel
    FROM monthly_summary m
    JOIN stats s ON m.region = s.region
    GROUP BY m.region, s.sd_pur, s.sd_fuel
)
SELECT
    region,
    ROUND(cov_num / NULLIF((n_minus1 * sd_pur * sd_fuel), 0), 4) AS pearson_r,
    CASE
        WHEN cov_num / NULLIF((n_minus1 * sd_pur * sd_fuel), 0) >  0.5 THEN 'Strong positive'
        WHEN cov_num / NULLIF((n_minus1 * sd_pur * sd_fuel), 0) >  0.2 THEN 'Moderate positive'
        WHEN cov_num / NULLIF((n_minus1 * sd_pur * sd_fuel), 0) < -0.5 THEN 'Strong negative'
        WHEN cov_num / NULLIF((n_minus1 * sd_pur * sd_fuel), 0) < -0.2 THEN 'Moderate negative'
        ELSE 'Weak / no correlation'
    END                                                           AS interpretation
FROM corr_parts
ORDER BY pearson_r DESC;
 
 
-- Fuel price quartile buckets — purchase volume by bracket
WITH monthly_region AS (
    SELECT
        p.purchase_region,
        FORMAT(p.purchase_date, 'yyyy-MM')  AS yr_month,
        COUNT(p.purchase_id)                AS purchases,
        AVG(f.gasoline_price_per_liter)     AS avg_fuel
    FROM EV_Purchase p
    JOIN FuelPrice f
      ON f.region = p.purchase_region
     AND YEAR(f.date)  = YEAR(p.purchase_date)
     AND MONTH(f.date) = MONTH(p.purchase_date)
    GROUP BY p.purchase_region, FORMAT(p.purchase_date, 'yyyy-MM')
),
quartiled AS (
    SELECT *,
        NTILE(4) OVER (ORDER BY avg_fuel) AS fuel_quartile
    FROM monthly_region
)
SELECT
    fuel_quartile,
    MIN(avg_fuel)         AS fuel_range_min,
    MAX(avg_fuel)         AS fuel_range_max,
    SUM(purchases)        AS total_purchases,
    ROUND(AVG(CAST(purchases AS FLOAT)), 1) AS avg_monthly_purchases
FROM quartiled
GROUP BY fuel_quartile
ORDER BY fuel_quartile;