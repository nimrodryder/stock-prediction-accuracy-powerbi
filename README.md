# Who calls the market right? Stock-prediction accuracy dashboard

A one-page **Power BI** dashboard and an **Excel** workbook built on a sample of 25,000 graded stock predictions
from [Eidolum](https://www.eidolum.com), a site that tracks public stock calls by Wall Street analysts,
YouTube creators and X accounts and grades each one against what the stock actually did.

![Dashboard](screenshots/dashboard.png)

## Key findings (whole sample)

- Overall accuracy is **53.8%**, only a little better than a coin flip.
- Bearish calls were right more often than bullish ones (59.1% vs 52.4%).
- YouTube creators scored 56.6%, Wall Street analysts 54.0%, X accounts 40.1%.
- ETF calls (64.1%) beat single-stock calls (53.8%); crypto calls were the weakest (39.6%).

## What each visual answers

| Visual | Question it answers |
| --- | --- |
| Date range slicer (+ source slicer) | How does everything look for the period (and source type) I pick? |
| KPI cards: Predictions, Accuracy % | How many calls are in view, and what share were right? |
| Top 10 forecasters (bar chart) | Who is most accurate, among forecasters with at least 20 graded calls? |
| Accuracy by month (line chart, with 3-month rolling average) | Is accuracy getting better or worse over time? |
| Accuracy by sector (bar chart) | In which sectors are calls easiest to get right? |
| Asset type x direction (matrix) | Are bullish or bearish calls more accurate, and on stocks, ETFs or crypto? |

The same page filtered to YouTube creators only (824 calls, 56.6% accurate):

![Dashboard filtered to YouTube](screenshots/dashboard_filtered.png)

## Data model

A star schema: one fact table and three dimension tables, one-to-many relationships, single-direction filtering.

```
Forecasters (1) ──┐
Tickers     (1) ──┼──< Predictions (fact, 25,000 rows)
Dates       (1) ──┘
```

| File | Grain | Columns |
| --- | --- | --- |
| `data/predictions.csv` | one graded prediction | prediction_id, forecaster_id, ticker, prediction_date, evaluation_date, direction, window_days, outcome |
| `data/forecasters.csv` | one forecaster (678) | forecaster_id, name, source_type |
| `data/tickers.csv` | one security (4,483) | ticker, sector, asset_type |
| Dates (DAX calculated table) | one day | Date, Year, Month Start, Month |

`outcome` is `hit`, `near` or `miss`. Accuracy counts a hit as 1 and a near as 0.5.

## DAX measures

```dax
Predictions Count = COUNTROWS ( Predictions )
Hits  = CALCULATE ( [Predictions Count], Predictions[outcome] = "hit" )
Nears = CALCULATE ( [Predictions Count], Predictions[outcome] = "near" )
Accuracy % = DIVIDE ( [Hits] + 0.5 * [Nears], [Predictions Count] )
Accuracy % (3M rolling) =
    CALCULATE ( [Accuracy %], DATESINPERIOD ( Dates[Date], MAX ( Dates[Date] ), -3, MONTH ) )
Accuracy % (20+ calls) = IF ( [Predictions Count] >= 20, [Accuracy %] )
```

The 20-call minimum keeps a forecaster with three lucky calls from topping the ranking.

## Excel workbook

`eidolum_predictions.xlsx` holds the same three tables as Excel Tables, plus:

- `forecaster_name`: `=XLOOKUP(B2, Forecasters!$A$2:$A$679, Forecasters!$B$2:$B$679, "Unknown")`
- `sector`: `=IFERROR(VLOOKUP(C2, Tickers!$A$2:$C$4484, 2, FALSE), "Unknown")`
- `points`: 1 / 0.5 / 0 per outcome, so the average of `points` is the accuracy rate
- `Pivot` sheet: a PivotTable on the Predictions table with average accuracy (Average of `points`) by sector (rows) and direction (columns)

## How the data was prepared

1. **SQL**: a read-only query on PostgreSQL ([`sql/export_snapshot.sql`](sql/export_snapshot.sql)) selected graded calls
   made from January 2023 onward by forecasters with at least 35 graded calls, then took a fixed random sample of 25,000.
2. **Cleaning**: internal database ids were replaced with new sequential ids; free-text sector labels from different
   sources were mapped to 11 standard sectors (tickers with no sector are "Other"); empty or near-constant columns were dropped.
3. **Power Query**: data types set (dates, whole numbers, text) before loading. The CSV folder is a parameter
   (`DataFolder`, default `C:\eidolum-bi\data`); change it under *Transform data > Edit parameters* to point at your copy of `data/`.

## Notes and limits

- This is a random sample, so a single forecaster's accuracy here is an estimate, not their full record.
- Few calls fall after June 2026, so the last months of the trend line are thin.
- The data holds no personal information: only public forecaster display names already shown on eidolum.com,
  no prices, price targets, quotes or links.
- Nothing here is investment advice.

## Files

```
eidolum_dashboard.pbix      Power BI report
pbip/                       same report as a Power BI Project (TMDL model + PBIR report, readable in git)
eidolum_predictions.xlsx    Excel workbook (lookups + PivotTable)
data/                       CSV sample
sql/export_snapshot.sql     export query
screenshots/                dashboard images
```
