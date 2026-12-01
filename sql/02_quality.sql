-- This file returns one audit table. Zero is expected for issue counts.
SELECT 'source_rows' AS check_name, COUNT(*) AS result FROM ridership
UNION ALL SELECT 'months',COUNT(DISTINCT YR_MTH) FROM ridership
UNION ALL SELECT 'earliest_month',MIN(YR_MTH) FROM ridership
UNION ALL SELECT 'latest_month',MAX(YR_MTH) FROM ridership
UNION ALL SELECT 'duplicate_keys',COUNT(*) FROM (
 SELECT YR_MTH,MODE,TTD_PTO_CODE,RAIL_LINE FROM ridership
 GROUP BY YR_MTH,MODE,TTD_PTO_CODE,RAIL_LINE HAVING COUNT(*)>1)
UNION ALL SELECT 'rows_lost_in_joins',
 (SELECT COUNT(*) FROM ridership)-(SELECT COUNT(*) FROM v_ridership)
UNION ALL SELECT 'negative_or_missing_values',COUNT(*) FROM v_ridership
 WHERE daily_journeys<0 OR daily_journeys IS NULL
UNION ALL SELECT 'missing_calendar_months',COUNT(*) FROM dim_month c
 WHERE NOT EXISTS (SELECT 1 FROM ridership r WHERE r.YR_MTH=c.month_key)
UNION ALL SELECT 'months_without_seven_modes',COUNT(*) FROM (
 SELECT month_key FROM v_monthly_mode GROUP BY month_key HAVING COUNT(*)<>7)
UNION ALL SELECT 'provisional_rows',SUM(is_provisional) FROM v_ridership;
