# 02 · Reading Execution Plans in SSMS: 3 Before-and-After Fixes

How to read an execution plan in SSMS and measure a fix with logical reads. Three slow queries on TEST_DB, each fixed and compared before and after.

- **Read the article:** [dev.to/alfat_dev](https://dev.to/alfat_dev)
- **Sample database:** [`database/TEST_DB_setup.sql`](../../database/TEST_DB_setup.sql)

## Scripts

| File | What it does |
|---|---|
| [`scripts/01-generate-data.sql`](scripts/01-generate-data.sql) | Adds ~60,000 rows to TEST_DB (500 customers, 20,000 orders, ~40,000 items). Safe to re-run. |
| [`scripts/02-demo-queries.sql`](scripts/02-demo-queries.sql) | The three cases. Press Ctrl+M first, then run one case at a time. |

## Results (from the author's run)

| Case | Before | After |
|---|---|---|
| 1. Missing index | Clustered Index Scan, 91 reads | Index Seek, 3 reads |
| 2. Column not in index | Clustered Index Scan, 91 reads | Index Seek (covering index), 2 reads |
| 3. `YEAR()`/`MONTH()` vs date range | Index Scan, 46 reads | Index Seek, 5 reads |

The generated order dates and customers are random, so your numbers may differ slightly.

## Images

| File | Shows |
|---|---|
| `images/01-scan-before-index.png` | Case 1 before: Clustered Index Scan with a Missing Index hint |
| `images/02-logical-reads-scan.png` | Messages tab: 91 logical reads |
| `images/03-seek-after-index.png` | Case 1 after: Index Seek |
| `images/04-extra-column-scan.png` | Case 2 before: Clustered Index Scan again |
| `images/05-scan-tooltip.png` | Operator tooltip: 20,015 rows read for 37 returned |
| `images/06-covering-index-seek.png` | Case 2 after: Index Seek with the covering index |
| `images/07-function-vs-range.png` | Case 3: Index Scan (92%) vs Index Seek (8%) |
