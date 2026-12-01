-- Q2: How did mode demand and journey share change between 2018 and 2025?
-- Both are complete calendar years. 2018 is an explicitly selected baseline,
-- before the 2019 disruption period and COVID; this is not a causal analysis.
WITH annual AS (
 SELECT year,mode_code,mode_name,
 SUM(estimated_monthly_journeys)/SUM(days_in_month) AS daily_journeys
 FROM v_monthly_mode WHERE year IN (2018,2025)
 GROUP BY year,mode_code,mode_name HAVING COUNT(*)=12
), shares AS (
 SELECT *,100.0*daily_journeys/SUM(daily_journeys) OVER(PARTITION BY year) AS share
 FROM annual
)
SELECT b.mode_name,ROUND(b.daily_journeys,0) AS daily_2018,
 ROUND(n.daily_journeys,0) AS daily_2025,
 ROUND(100.0*(n.daily_journeys/b.daily_journeys-1),2) AS change_pct,
 ROUND(b.share,2) AS share_2018_pct,ROUND(n.share,2) AS share_2025_pct,
 ROUND(n.share-b.share,2) AS share_change_pp
FROM shares b JOIN shares n ON b.mode_code=n.mode_code
WHERE b.year=2018 AND n.year=2025 ORDER BY share_change_pp DESC;
