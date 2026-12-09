---
title: 2 Database Mistakes in AI-Generated Code, Measured in SSMS
published: false
tags: sqlserver, ai, database, performance
---

AI coding assistants write SQL that works. The problem is that it works on a test table with 15 rows, and then the app slows down once the table has real data.

When I review code an AI assistant helped write, two database patterns are the first things I look for: **a query inside a loop** (the N+1 problem) and **loading a whole table to filter it in code**. This article measures both in SSMS, with before-and-after numbers.

## Setup

Same TEST_DB and data as the previous articles (about 20,000 orders and 40,000 order items). If you don't have the data yet, run [01-generate-data.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/02-reading-execution-plans/scripts/01-generate-data.sql).

Script for this article: [01-demo-queries.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/04-database-mistakes-in-ai-generated-code/scripts/01-demo-queries.sql). Run everything in **one** query window.

## Mistake 1: The N+1 Query

Ask for "all items of a customer's orders" and you often get code shaped like this:

```python
orders = db.query(
    "SELECT ORDER_ID FROM TR_ORDER WHERE CUSTOMER_ID = ?", 42)

for order in orders:
    items = db.query(
        "SELECT * FROM TR_ORDER_ITEM WHERE ORDER_ID = ?",
        order.ORDER_ID)
```

One query for the orders, then **one more query per order**: N+1 queries. It looks clean, and on test data it's fast.

The script simulates this loop in T-SQL and prints a one-row summary. Logical reads are measured with `sys.dm_exec_requests` for the whole block.

**Before (N+1 loop):** 48 queries for 47 orders.

![N+1 loop: 48 queries, 8274 logical reads, 1408 ms](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/01-n-plus-1-summary.png)

**Fix:** let the database do the join, in one query.

```sql
SELECT oi.ORDER_ID, oi.GAME_ID, oi.QUANTITY, oi.UNIT_PRICE
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.CUSTOMER_ID = 42;
```

**After (one JOIN):** same 84 rows.

![One JOIN: 1 query, 370 logical reads, 29 ms](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/03-one-join-summary.png)

| | N+1 loop | One JOIN |
|---|---|---|
| Queries | 48 | 1 |
| Rows | 84 | 84 |
| Logical reads | 8,274 | 370 |
| Time | 1,408 ms | 29 ms |

Two honest notes about these numbers:

- **The read count is this bad because of two problems at once.** `TR_ORDER_ITEM.ORDER_ID` is a foreign key with no index (see [the previous article](https://dev.to/alfat_dev)), so every query in the loop scans the whole items table. That combination is common in AI-built apps: the AI writes the loop, and nobody adds the index.
- **The real cost is even higher.** The loop ran inside SQL Server. SSMS **Client Statistics** (Shift+Alt+S) shows 99 SELECT statements but only **1 server roundtrip**. A real app sends 48 separate queries over the network, and each one adds a roundtrip on top of these numbers.

![Client Statistics: 99 SELECT statements, 1 server roundtrip](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/02-n-plus-1-roundtrip.png)

## Mistake 2: Load Everything, Filter in Code

Ask for "pending orders in June 2026" and you may get this:

```python
orders = db.query("SELECT * FROM TR_ORDER")

pending = [
    o for o in orders
    if o.STATUS == "PENDING"
    and o.ORDER_DATE.year == 2026
    and o.ORDER_DATE.month == 6
]
```

The result is correct. But the database sends **every row** to the app, and the app throws almost all of them away.

**Before:** `SELECT *` returns all 20,015 orders, 91 logical reads.

![Messages tab: 20015 rows, 91 logical reads](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/04-select-all-reads.png)

**Fix:** an index that matches the filter, and a query that filters in the database and asks only for the columns it needs.

```sql
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE)
    INCLUDE (CUSTOMER_ID);

SELECT ORDER_ID, ORDER_DATE, CUSTOMER_ID
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
```

**After:** 37 rows, 2 logical reads.

![Messages tab: 37 rows, 2 logical reads](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/05-filtered-reads.png)

Logical reads show the work inside SQL Server. **Client Statistics** shows what travels over the network to the app. Trial 1 is `SELECT *`, Trial 2 is the `CREATE INDEX`, Trial 3 is the filtered query:

![Client Statistics: 538205 bytes vs 1295 bytes](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/04-database-mistakes-in-ai-generated-code/images/06-client-statistics.png)

| | `SELECT *`, filter in code | Filter in SQL + index |
|---|---|---|
| Rows sent to the app | 20,015 | 37 |
| TDS packets from server | 132 | 1 |
| Bytes from server | 538,205 | 1,295 |
| Logical reads | 91 | 2 |

About **415 times less data** over the network. And the gap grows with the table: `SELECT *` sends more data every day the table grows, while the filtered query only grows with the rows that actually match.

## Summary

| Mistake | Before | After |
|---|---|---|
| N+1 query | 48 queries, 8,274 reads, 1,408 ms | 1 query, 370 reads, 29 ms |
| Filter in code | 20,015 rows, 538 KB | 37 rows, 1.3 KB |

What to check in AI-generated code:

1. **A query inside a loop?** Replace it with one query and a `JOIN`.
2. **`SELECT *` with no `WHERE`?** Move the filter into SQL and list only the columns you need.
3. **Foreign key columns without an index?** Add one. SQL Server doesn't, and generated schemas often skip it.
4. **Test with real data volumes.** Both mistakes are invisible with 15 rows.

To remove the demo index afterwards:

```sql
DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER;
```
