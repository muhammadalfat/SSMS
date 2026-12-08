---
title: Reading JOINs in SSMS Execution Plans: Nested Loops, Hash Match, and Merge Join
published: false
tags: sqlserver, sql, database, performance
---

SQL Server has three ways to join two tables: **Nested Loops**, **Hash Match**, and **Merge Join**. This article shows all three on the same two tables, and how one missing index decides which one you get.

The missing index is a common one: **SQL Server does not create an index for a foreign key automatically**. In TEST_DB, `TR_ORDER_ITEM.ORDER_ID` references `TR_ORDER`, but has no index. Foreign keys without an index are one of the first things I check when I start working with a new database.

## Setup

This article uses the data from [the previous article](https://dev.to/alfat_dev/reading-execution-plans-in-ssms-3-before-and-after-fixes-5eg0) (about 20,000 orders and 40,000 order items). If you don't have it yet, run [01-generate-data.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/02-reading-execution-plans/scripts/01-generate-data.sql) on TEST_DB.

Script for this article: [01-demo-queries.sql](https://github.com/muhammadalfat/SSMS/blob/main/articles/03-reading-joins-in-execution-plans/scripts/01-demo-queries.sql)

Press **Ctrl+M**, run the SETUP block, then run the queries **in order**: both "before" queries first, then the index, then both "after" queries.

## How a Join Looks in a Plan

A join operator has two inputs. The **top** input is read first; the **bottom** input is matched against it.

| Operator | How it works | Good for |
|---|---|---|
| Nested Loops | For each top row, look up the matching rows below | Few rows on top, an index below |
| Hash Match | Build a hash table from the top input, then read the bottom input | Large, unsorted inputs |
| Merge Join | Read both inputs side by side, both sorted on the join column | Large inputs that are already sorted |

## Case 1: Few Rows

The items of one customer's orders:

```sql
SELECT o.ORDER_ID, oi.GAME_ID, oi.QUANTITY, oi.UNIT_PRICE
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.CUSTOMER_ID = 42;
```

**Before:** a **Hash Match**. Finding the customer's 47 orders is cheap (an Index Seek). But with no index on `ORDER_ID`, SQL Server reads **all 40,021 items** to find 84 of them. SQL Server's own hint says it: **Missing Index, impact 98%**.

![Hash Match with a Clustered Index Scan on TR_ORDER_ITEM](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/01-hash-match-few-rows.png)

In the Messages tab, `Workfile` and `Worktable` are the workspace for the hash table. `TR_ORDER_ITEM` costs **171 logical reads**:

![Messages tab: 171 logical reads on TR_ORDER_ITEM](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/02-reads-hash-match.png)

**Fix:** index the foreign key column. The `INCLUDE` columns let the index answer the query alone, without going back to the table.

```sql
CREATE NONCLUSTERED INDEX IX_TR_ORDER_ITEM_ORDER_ID
    ON dbo.TR_ORDER_ITEM (ORDER_ID)
    INCLUDE (GAME_ID, QUANTITY, UNIT_PRICE);
```

**After:** a **Nested Loops**. For each of the 47 orders, SQL Server seeks straight to its items.

![Nested Loops with an Index Seek on TR_ORDER_ITEM](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/03-nested-loops.png)

**Scan count 47** is one seek per order. `TR_ORDER_ITEM` drops from **171 to 116 logical reads**, and the worktables are gone:

![Messages tab: Scan count 47, 116 logical reads](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/04-reads-nested-loops.png)

The gain is smaller than you might expect: 47 seeks still cost about 2–3 pages each. Nested Loops is cheap per row, so it only wins when the top input is small.

## Case 2: Many Rows

The items of all cancelled orders (about 5% of orders):

```sql
SELECT o.ORDER_ID, o.ORDER_DATE, oi.GAME_ID, oi.QUANTITY
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.STATUS = N'CANCELLED';
```

**Before:** a **Hash Match** again. Both tables are scanned: 1,001 cancelled orders join to 2,002 items. Logical reads: **91** on `TR_ORDER`, **171** on `TR_ORDER_ITEM`.

![Hash Match with Clustered Index Scans on both tables](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/05-hash-match-many-rows.png)

**After** (same index): not Nested Loops this time, but a **Merge Join**.

![Merge Join after adding the index](https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/03-reading-joins-in-execution-plans/images/06-merge-join.png)

Why? 1,001 seeks would cost more than reading the index once. And both inputs are already sorted by `ORDER_ID`: `TR_ORDER` by its primary key, `TR_ORDER_ITEM` by the new index. So SQL Server reads both side by side, with no hash table. `TR_ORDER_ITEM` drops from **171 to 156 logical reads**, and the worktables are gone.

There's still a Missing Index hint (21%). Both tables are now read through an index sorted by `ORDER_ID`, so the remaining hint most likely targets the `STATUS` filter on `TR_ORDER`, not the join. Right-click the plan → **Missing Index Details** to see the exact suggestion. The previous article covers that kind of fix.

## Summary

| Query | Before | After |
|---|---|---|
| One customer (84 items) | Hash Match, 171 reads | Nested Loops, 116 reads |
| Cancelled orders (2,002 items) | Hash Match, 171 reads | Merge Join, 156 reads |

*Reads on `TR_ORDER_ITEM`. Reads on `TR_ORDER` didn't change: 2 and 91.*

Takeaways:

1. **Index your foreign key columns.** SQL Server won't do it for you.
2. **No join type is "bad".** The same index gave Nested Loops for few rows and Merge Join for many rows. SQL Server picks by row count.
3. **Hash Match on a small query is a hint.** If the top input is small but the bottom input is fully scanned, look for a missing index on the join column.
4. **Scan count** in the Messages tab tells you how many times a Nested Loops looked up the inner table.

To remove the demo index afterwards:

```sql
DROP INDEX IF EXISTS IX_TR_ORDER_ITEM_ORDER_ID
    ON dbo.TR_ORDER_ITEM;
```
