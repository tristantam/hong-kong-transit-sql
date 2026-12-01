-- Compare matching months, not eight months of 2026 with all of 2025.
WITH cutoff AS (SELECT MAX(month_number) AS m FROM dim_month WHERE year=2026),
periods AS (
 SELECT year,mode_code,mode_name,
 SUM(estimated_monthly_journeys)/SUM(days_in_month) AS daily_journeys,
 SUM(provisional_source_rows) AS provisional_rows
 FROM v_monthly_mode WHERE year IN (2025,2026)
 AND month_number<=(SELECT m FROM cutoff)
 GROUP BY year,mode_code,mode_name
 HAVING COUNT(*)=(SELECT m FROM cutoff)
)
SELECT n.mode_name,ROUND(b.daily_journeys,0) AS daily_2025_ytd,
 ROUND(n.daily_journeys,0) AS daily_2026_ytd,
 ROUND(100.0*(n.daily_journeys/b.daily_journeys-1),2) AS change_pct,
 n.provisional_rows
FROM periods n JOIN periods b ON n.mode_code=b.mode_code
WHERE n.year=2026 AND b.year=2025 ORDER BY change_pct DESC;
