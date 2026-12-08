---
title: Reading Execution Plans in SSMS: 3 Before-and-After Fixes
published: false
tags: sqlserver, sql, database, performance
---

In the [previous article](https://dev.to/alfat_dev/getting-started-with-sql-server-management-studio-ssms-a-practical-guide-for-developers-16f6) I mentioned that **Ctrl+M** is my first step whenever a query is slow during performance testing. This article shows what I look at after pressing it.

As a system analyst, I review a lot of queries written for reports and screens. Most of the slow ones come down to the same three patterns: a missing index, an index that doesn't cover all the columns, or a function wrapped around a date column. Those are the three cases below.

We'll run three slow queries on **TEST_DB**, read their execution plans, fix them, and measure the difference. Each fix is shown as a before-and-after.

## Setup

Execution plans only get interesting with enough rows. On top of TEST_DB from the first article, run this script to add about 60,000 rows (500 customers, 20,000 orders, ~40,000 order items):

Script on GitHub: [01-generate-data.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/02-reading-execution-plans/scripts/01-generate-data.sql)

Then, in a new query window:

1. Press **Ctrl+M** to turn on **Include Actual Execution Plan**.
2. Run this once, so the **Messages** tab shows how much data each query reads:

```sql
USE TEST_DB;
GO
SET STATISTICS IO ON;
```

All demo queries are in [02-demo-queries.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/02-reading-execution-plans/scripts/02-demo-queries.sql). Run one case at a time: highlight it, press **F5**.

## How to Read a Plan in 30 Seconds

- Read **right to left**: data starts at the rightmost operator and flows to `SELECT`.
- **Cost %** shows which operator is the most expensive.
- **"37 of 175 (21%)"** means 37 rows actually came out, and SQL Server estimated 175.
- In the Messages tab, **logical reads** is the number of 8 KB pages read. This is our before-and-after number: lower is better.

| Operator | What it means |
|---|---|
| Clustered Index Scan | Reads the whole table |
| Index Scan | Reads a whole nonclustered index |
| Index Seek | Jumps straight to the matching rows |

## Case 1: Scan → Seek

Find pending orders in June 2026:

```sql
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
```

**Before:** a **Clustered Index Scan**. SQL Server reads all 20,015 orders to return 37. The green **Missing Index** line at the top is SQL Server suggesting an index (estimated impact: 78%).

![Clustered Index Scan with a Missing Index hint](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/01-scan-before-index.png)

![Messages tab: 91 logical reads](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/02-logical-reads-scan.png)

**Fix:** an index that matches the `WHERE` clause.

```sql
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE);
```

**After:** an **Index Seek**. Logical reads drop from **91 to 3**.

![Index Seek after adding the index](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/03-seek-after-index.png)

> **Tip:** `ORDER_DATE` is `DATETIME2(0)`. When I first wrote the dates as plain strings (`'2026-06-01'`), the seek plan had four extra operators (Constant Scan, Compute Scalar, Concatenation, Merge Interval) because of the type mismatch. Casting the dates to the column's type kept the plan clean.

## Case 2: One Extra Column, Index Ignored

Same filter, but now we also need `CUSTOMER_ID`:

```sql
SELECT ORDER_ID, ORDER_DATE, CUSTOMER_ID
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
```

**Before:** back to a **Clustered Index Scan**, 91 logical reads. The new index is ignored.

![Clustered Index Scan again after adding CUSTOMER_ID](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/04-extra-column-scan.png)

Why? `CUSTOMER_ID` isn't in the index, so for every matching row SQL Server would need a **Key Lookup**: a trip back to the table. It estimated 175 rows, so 175 trips. Reading the whole table was cheaper.

Hover over an operator to see the details. **Actual Number of Rows Read: 20015** for only **37** rows returned:

![Tooltip of the Clustered Index Scan](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/05-scan-tooltip.png)

**Fix:** add `CUSTOMER_ID` to the index as an included column (a *covering index*):

```sql
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE)
    INCLUDE (CUSTOMER_ID)
    WITH (DROP_EXISTING = ON);
```

**After:** an **Index Seek** again. Logical reads drop from **91 to 2**.

![Index Seek with the covering index](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/06-covering-index-seek.png)

## Case 3: Function on a Column

Both queries return the same 794 orders from June 2026. Highlight **both** and run them together, so SSMS compares their cost in one batch:

```sql
-- Before: function on the column
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE YEAR(ORDER_DATE) = 2026
  AND MONTH(ORDER_DATE) = 6;

-- After: plain date range
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
```

![Index Scan with YEAR/MONTH vs Index Seek with a date range](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/02-reading-execution-plans/images/07-function-vs-range.png)

| | `YEAR()` / `MONTH()` | Date range |
|---|---|---|
| Operator | Index Scan | Index Seek |
| Logical reads | 46 | 5 |
| Cost (relative to the batch) | 92% | 8% |
| Rows: actual of estimated | 794 of 1177 | 794 of 781 |

With `YEAR(ORDER_DATE)`, SQL Server has to calculate the year of every row before it can compare, so it scans the whole index. The estimate is also worse (1177 vs. 794 actual). With a plain range on the column, it seeks straight to June.

This one is easy to miss in code review: `YEAR(ORDER_DATE) = 2026` reads naturally, which is why it keeps showing up in monthly report queries. When I see a function on a column in a `WHERE` clause, I rewrite it as a range first.

## Summary

| Case | Before | After |
|---|---|---|
| Missing index | Scan, 91 reads | Seek, 3 reads |
| Column not in index | Scan, 91 reads | Seek, 2 reads |
| Function on column | Scan, 46 reads | Seek, 5 reads |

A quick checklist for the next slow query:

1. **Ctrl+M**, run it, and find the operator with the highest cost.
2. A **Scan** that returns few rows means a missing or unusable index.
3. Check the **Missing Index** hint, but treat it as a suggestion, not an order.
4. Compare **logical reads** before and after. Numbers, not feelings.

To remove the demo index afterwards:

```sql
DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER;
```
