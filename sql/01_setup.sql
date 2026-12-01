-- A separate project database. Source CSV values are preserved as text.
CREATE TABLE ridership (
 YR_MTH TEXT NOT NULL, MODE TEXT NOT NULL, TTD_PTO_CODE TEXT NOT NULL,
 RAIL_LINE TEXT NOT NULL, AVG_DAILY_PAX TEXT NOT NULL,
 AVG_DAILY_PAX_INDI TEXT NOT NULL,
 PRIMARY KEY (YR_MTH, MODE, TTD_PTO_CODE, RAIL_LINE)
);
CREATE TABLE dim_mode (mode_code TEXT PRIMARY KEY, mode_name TEXT NOT NULL);
INSERT INTO dim_mode VALUES
 ('Ferries','Ferries'), ('Fran_Bus','Franchised buses'),
 ('LRB','MTR buses (Northwest New Territories)'), ('PLB','Public light buses'),
 ('RS','Residents services'), ('Railways','Railways'), ('TAX','Taxis');
CREATE TABLE dim_month (
 month_key TEXT PRIMARY KEY, month_start TEXT NOT NULL,
 year INTEGER NOT NULL, month_number INTEGER NOT NULL, days_in_month INTEGER NOT NULL
);
-- The importer validates all numeric values before loading. Empty rail types
-- mean not applicable, not an unknown railway line.
CREATE VIEW v_ridership AS
SELECT r.YR_MTH AS month_key, c.month_start, c.year, c.month_number,
 c.days_in_month, r.MODE AS mode_code, m.mode_name,
 r.TTD_PTO_CODE AS operator_code, NULLIF(r.RAIL_LINE,'') AS rail_type,
 CAST(r.AVG_DAILY_PAX AS REAL)*1000.0 AS daily_journeys,
 r.AVG_DAILY_PAX_INDI AS source_flag,
 CASE WHEN r.AVG_DAILY_PAX_INDI='#' THEN 1 ELSE 0 END AS is_provisional
FROM ridership r
JOIN dim_mode m ON m.mode_code=r.MODE
JOIN dim_month c ON c.month_key=r.YR_MTH;
-- Aggregate within a month first. Monthly daily averages are not additive
-- across months; annual averages must be weighted by calendar days.
CREATE VIEW v_monthly_mode AS
SELECT month_key, month_start, year, month_number, days_in_month,
 mode_code, mode_name, SUM(daily_journeys) AS daily_journeys,
 SUM(daily_journeys*days_in_month) AS estimated_monthly_journeys,
 SUM(is_provisional) AS provisional_source_rows
FROM v_ridership
GROUP BY month_key, month_start, year, month_number, days_in_month,
 mode_code, mode_name;
