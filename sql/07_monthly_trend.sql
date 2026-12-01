-- Calendar self-join finds the same month last year even if months are absent.
WITH totals AS (
 SELECT month_start,month_key,SUM(daily_journeys) AS daily_journeys,
 SUM(provisional_source_rows) AS provisional_source_rows
 FROM v_monthly_mode GROUP BY month_start,month_key
)
SELECT n.month_start,ROUND(n.daily_journeys,0) AS daily_journeys,
 ROUND(100.0*(n.daily_journeys/NULLIF(b.daily_journeys,0)-1),2) AS yoy_pct,
 n.provisional_source_rows
FROM totals n LEFT JOIN totals b ON b.month_start=date(n.month_start,'-1 year')
ORDER BY n.month_start;
