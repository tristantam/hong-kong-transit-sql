# Hong Kong public transport demand

A SQL case study for a transport planning team: how has recorded journey demand shifted across public transport modes, and which patterns deserve further investigation?

## Open the project

1. Open `report.html` in a browser for the findings and charts.
2. Extract `hong_kong_transit.db.zip`, then open `hong_kong_transit.db` in DB Browser for SQLite. Alternatively, run `python3 run_project.py` to build the database.
3. Open Execute SQL and paste any query from `sql/02_quality.sql` onward. Run it to reproduce the corresponding `results/` CSV.

This project database contains the source data, calendar, mode lookup, and saved analysis views also created in DB Browser. Run the SELECT queries on this database; the setup script is for rebuilding an empty database.

## Three questions

1. Which modes have the largest journey shares in the latest source month?
2. How did demand and mode shares change between the complete years 2018 and 2025?
3. Which months show recurring higher or lower demand in 2023–2025?

Supplement: compare January–August 2026 with January–August 2025 and inspect the full monthly trend.

## Findings

- In August 2026, railways account for **46.12%** and franchised buses **31.58%** of recorded journeys. The denominator includes seven modes in this table, not all travel in Hong Kong.
- Railway average daily journeys declined **5.03%** from 2018 to 2025, while their share increased **1.87 percentage points**. A larger share does not imply growth in absolute demand.
- Public light bus daily journeys fell **17.09%**, and their share fell **1.26 percentage points** over the same period.
- November's normalized demand index averaged **104.63** in 2023–2025; April averaged **96.98**. These are exploratory recurring patterns, not a seasonal forecast.

## Charts

![Latest journey shares](charts/latest_mix.svg)

![Monthly demand trend](charts/monthly_trend.svg)

![Recent monthly demand pattern](charts/monthly_pattern.svg)

## Data and definitions

Source: Hong Kong Transport Department, Monthly Traffic and Transport Digest, Table 2.1S. Snapshot copied from the downloaded file on 26 November 2026. Coverage: January 2013–August 2026; 2,750 records, 164 consecutive months, seven modes.

- Dataset: https://data.gov.hk/en-data/dataset/hk-td-tis_17-monthly-traffic-and-transport-digest-csv
- Original CSV: https://www.td.gov.hk/datagovhk_tis/mttd-csv/en/table21s_eng.csv
- Data dictionary: https://www.td.gov.hk/datagovhk_tis/mttd-csv/en/mttd_dataspec_eng.pdf (Table 2.1S, code tables, symbols)
- Source terms: https://data.gov.hk/en/terms-and-conditions

One source row is a month × mode × operator × rail-service-type combination. Rail type splits MTR lines, Airport Express, and Light Rail; it does not identify individual metro lines or stations. Railway rows also include Hong Kong Tramways. The Local rail category includes cross-boundary services.

`AVG_DAILY_PAX` is in thousands of passenger journeys per day: multiply by 1,000. Journeys are not unique people. `#` marks provisional figures; 27 source rows have this flag and are retained. Taxi and red-minibus figures are estimates. Tramway coverage changes after 2020. See the source dictionary for scope and definitions.

## Method

Source CSV is preserved unchanged. The raw table retains original text values. An importer validates dates, numeric values, flags, and the composite key before publishing a rebuilt database. The analytical view joins a mode lookup and calendar and converts units. SQL does the analytical calculations; Python imports data, runs SQL, exports results, checks arithmetic, and draws charts.

Monthly totals across operators use the sum of daily averages for the same month. A year's daily average equals SUM(monthly daily journeys × days in month) / SUM(days in month). Do not add monthly daily averages and label the result annual journeys. Reconstructed journey totals are estimates based on published averages.

2018 is a selected baseline before the 2019 disruption period and COVID. Changes since then also include service/network and population changes; they do not isolate consumer preference or a causal effect. Full years are compared only with full years. Partial 2026 is compared with the same months in 2025.

For seasonality, divide each month's system daily average by its own year's day-weighted average, multiply by 100, and average that index across 2023–2025. Each year receives equal weight. A value of 100 means that year's average daily demand. Reopening, trend, holidays, weather, and only three years of observations limit interpretation.

We analyze modes rather than raw operator growth across the 2023 Citybus/NWFB consolidation, which changes operator coverage. Source codes and all historical rows are retained. No artificial joins or extra datasets were added to demonstrate skills.

## Checks and limitations

`results/validation.json` records the source SHA-256 and checks: no duplicate keys, missing calendar months, lost join rows, negative/missing values, or months missing a mode. Latest mode totals and 2018/2025 weighted means also agree with independent raw-CSV Decimal calculations. Shares sum to 100% within displayed rounding. The SQLite integrity check passes.

A complete calendar does not imply every operator exists in every month: NWFB has 126 months and ends in June 2023. Presence of a mode does not establish completeness of every service within it. We have not reconciled every value to a second independently published official table.

This dataset cannot measure delays, crowding, route profitability, passenger satisfaction, or who switched modes. A trip involving multiple boardings is not a unique traveler. Recommendations identify follow-up investigations rather than prescribe service cuts or additions.

## Recommendations

Investigate public light bus demand changes by route, district, service frequency, and competing services. Check high-demand autumn periods against route-level loads and service supply before changing schedules. Track absolute volume alongside share so a higher share is not misreported as demand growth. Keep provisional data visible and refresh it when revisions arrive.

## Reproduce

Requires Python 3.9+ with SQLite window-function support (SQLite 3.25+) and only standard-library modules for the database and query exports:

```sh
python3 run_project.py
```

An optional CSV path may be supplied. Saved results are also available under Browse Data as `analysis_00_quality` through `analysis_05_monthly_trend`. Their definitions are in `sql/saved_views.sql`.

The build intentionally targets this snapshot and its fixed analysis years; review the queries before reusing them for a different period. The report and charts are a fixed presentation of this snapshot. Rebuilding the database/results does not automatically refresh the report text or images.

## Skills demonstrated

SQL filtering, aggregation, joins, calendar-based comparisons, CTEs, window functions, source-unit validation, weighted averages, descriptive analysis, and business communication. See `interview_guide.txt` for a short walkthrough. AI assisted implementation and writing; the guide supports learning and checking the work before presenting it in interviews.
