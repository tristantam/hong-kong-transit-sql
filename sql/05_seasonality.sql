-- Q3: Which months repeatedly have higher or lower system demand?
-- Normalize each month to its own year's day-weighted daily average.
-- 2023-25 are recent complete years; reopening and trend still confound seasonality.
WITH monthly AS (
 SELECT year,month_number,SUM(daily_journeys) AS daily_journeys,
 MAX(days_in_month) AS days_in_month FROM v_monthly_mode
 WHERE year BETWEEN 2023 AND 2025 GROUP BY year,month_number
), annual AS (
 SELECT year,SUM(daily_journeys*days_in_month)/SUM(days_in_month) AS daily_average
 FROM monthly GROUP BY year HAVING COUNT(*)=12
), indexed AS (
 SELECT m.*,100.0*m.daily_journeys/a.daily_average AS demand_index
 FROM monthly m JOIN annual a USING(year)
)
SELECT month_number,COUNT(*) AS years_observed,
 ROUND(AVG(demand_index),2) AS average_index,
 ROUND(MIN(demand_index),2) AS minimum_index,
 ROUND(MAX(demand_index),2) AS maximum_index
FROM indexed GROUP BY month_number ORDER BY month_number;
