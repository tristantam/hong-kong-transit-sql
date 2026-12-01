-- Q1: Which modes account for the most journeys in the latest source month?
WITH latest AS (
 SELECT * FROM v_monthly_mode
 WHERE month_key=(SELECT MAX(month_key) FROM v_monthly_mode)
)
SELECT month_key,mode_name,ROUND(daily_journeys,0) AS daily_journeys,
 ROUND(100.0*daily_journeys/SUM(daily_journeys) OVER (),2) AS journey_share_pct,
 provisional_source_rows
FROM latest ORDER BY daily_journeys DESC;
