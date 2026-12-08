# 03 · Reading JOINs in SSMS Execution Plans: Nested Loops, Hash Match, and Merge Join

How SQL Server joins two tables, and how one missing index on a foreign key column decides which join operator you get. Same two tables, same index, three different join operators.

- **Read the article:** [dev.to/alfat_dev](https://dev.to/alfat_dev)
- **Sample database:** [`database/TEST_DB_setup.sql`](../../database/TEST_DB_setup.sql)
- **Extra data (required):** [`articles/02-reading-execution-plans/scripts/01-generate-data.sql`](../02-reading-execution-plans/scripts/01-generate-data.sql)

## Script

| File | What it does |
|---|---|
| [`scripts/01-demo-queries.sql`](scripts/01-demo-queries.sql) | Setup, two "before" queries, the index on `TR_ORDER_ITEM.ORDER_ID`, and two "after" queries. Press Ctrl+M first and run in order. |

## Results (from the author's run)

| Query | Before | After |
|---|---|---|
| One customer (84 items) | Hash Match, 171 reads | Nested Loops, 116 reads |
| Cancelled orders (2,002 items) | Hash Match, 171 reads | Merge Join, 156 reads |

Reads are on `TR_ORDER_ITEM`. The generated data is random, so your numbers may differ slightly.

## Images

| File | Shows |
|---|---|
| `images/01-hash-match-few-rows.png` | Case 1 before: Hash Match, full scan of `TR_ORDER_ITEM`, Missing Index hint |
| `images/02-reads-hash-match.png` | Messages tab: Workfile, Worktable, 171 logical reads |
| `images/03-nested-loops.png` | Case 1 after: Nested Loops with an Index Seek |
| `images/04-reads-nested-loops.png` | Messages tab: Scan count 47, 116 logical reads |
| `images/05-hash-match-many-rows.png` | Case 2 before: Hash Match, scans on both tables |
| `images/06-merge-join.png` | Case 2 after: Merge Join |
