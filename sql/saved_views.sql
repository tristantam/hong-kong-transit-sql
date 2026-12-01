-- Saved analyses used in DB Browser. Supporting views are defined in 01_setup.sql.

CREATE VIEW analysis_00_quality AS
SELECT 'source_rows' AS check_name, COUNT(*) AS result FROM ridership
UNION ALL SELECT 'months',COUNT(DISTINCT YR_MTH) FROM ridership
UNION ALL SELECT 'duplicate_keys',COUNT(*) FROM (
 SELECT YR_MTH,MODE,TTD_PTO_CODE,RAIL_LINE FROM ridership
 GROUP BY YR_MTH,MODE,TTD_PTO_CODE,RAIL_LINE HAVING COUNT(*)>1)
UNION ALL SELECT 'rows_lost_in_joins',
(SELECT COUNT(*) FROM ridership)-(SELECT COUNT(*) FROM v_ridership)
UNION ALL SELECT 'negative_or_missing_values',COUNT(*) FROM v_ridership
WHERE daily_journeys<0 OR daily_journeys IS NULL
UNION ALL SELECT 'missing_calendar_months',COUNT(*) FROM dim_month c
WHERE NOT EXISTS(SELECT 1 FROM ridership r WHERE r.YR_MTH=c.month_key)
UNION ALL SELECT 'months_without_seven_modes',COUNT(*) FROM (
SELECT month_key FROM v_monthly_mode GROUP BY month_key HAVING COUNT(*)<>7)
UNION ALL SELECT 'provisional_rows',SUM(is_provisional) FROM v_ridership;

CREATE VIEW analysis_01_latest_mix AS
WITH latest AS (SELECT * FROM v_monthly_mode
 WHERE month_key=(SELECT MAX(month_key) FROM v_monthly_mode))
SELECT month_key,mode_name,ROUND(daily_journeys,0) AS daily_journeys,
ROUND(100.0*daily_journeys/SUM(daily_journeys) OVER (),2) AS journey_share_pct,
provisional_source_rows FROM latest ORDER BY daily_journeys DESC;

CREATE VIEW analysis_02_demand_shift AS
WITH annual AS (
 SELECT year,mode_code,mode_name,
 SUM(estimated_monthly_journeys)/SUM(days_in_month) AS daily_journeys
 FROM v_monthly_mode WHERE year IN (2018,2025)
 GROUP BY year,mode_code,mode_name HAVING COUNT(*)=12
), shares AS (
 SELECT *,100.0*daily_journeys/SUM(daily_journeys) OVER(PARTITION BY year) AS share FROM annual
)
SELECT b.mode_name,ROUND(b.daily_journeys,0) AS daily_2018,
ROUND(n.daily_journeys,0) AS daily_2025,
ROUND(100.0*(n.daily_journeys/b.daily_journeys-1),2) AS change_pct,
ROUND(b.share,2) AS share_2018_pct,ROUND(n.share,2) AS share_2025_pct,
ROUND(n.share-b.share,2) AS share_change_pp
FROM shares b JOIN shares n ON b.mode_code=n.mode_code
WHERE b.year=2018 AND n.year=2025 ORDER BY share_change_pp DESC;

CREATE VIEW analysis_03_monthly_pattern AS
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

CREATE VIEW analysis_04_matched_ytd AS
WITH cutoff AS (SELECT MAX(month_number) AS m FROM dim_month WHERE year=2026),
periods AS (
 SELECT year,mode_code,mode_name,
 SUM(estimated_monthly_journeys)/SUM(days_in_month) AS daily_journeys,
 SUM(provisional_source_rows) AS provisional_rows
 FROM v_monthly_mode WHERE year IN (2025,2026)
 AND month_number<=(SELECT m FROM cutoff)
 GROUP BY year,mode_code,mode_name HAVING COUNT(*)=(SELECT m FROM cutoff)
)
SELECT n.mode_name,ROUND(b.daily_journeys,0) AS daily_2025_ytd,
ROUND(n.daily_journeys,0) AS daily_2026_ytd,
ROUND(100.0*(n.daily_journeys/b.daily_journeys-1),2) AS change_pct,
n.provisional_rows FROM periods n JOIN periods b ON n.mode_code=b.mode_code
WHERE n.year=2026 AND b.year=2025 ORDER BY change_pct DESC;

CREATE VIEW analysis_05_monthly_trend AS
WITH totals AS (
 SELECT month_start,month_key,SUM(daily_journeys) AS daily_journeys,
 SUM(provisional_source_rows) AS provisional_source_rows
 FROM v_monthly_mode GROUP BY month_start,month_key
)
SELECT n.month_start,ROUND(n.daily_journeys,0) AS daily_journeys,
ROUND(100.0*(n.daily_journeys/NULLIF(b.daily_journeys,0)-1),2) AS yoy_pct,
n.provisional_source_rows FROM totals n LEFT JOIN totals b
ON b.month_start=date(n.month_start,'-1 year') ORDER BY n.month_start;
