# 04 · 2 Database Mistakes in AI-Generated Code, Measured in SSMS

Two database patterns that often show up in AI-generated code, measured before and after in SSMS: the N+1 query (a query inside a loop) and loading a whole table to filter it in code.

- **Read the article:** [dev.to/alfat_dev](https://dev.to/alfat_dev)
- **Sample database:** [`database/TEST_DB_setup.sql`](../../database/TEST_DB_setup.sql)
- **Extra data (required):** [`articles/02-reading-execution-plans/scripts/01-generate-data.sql`](../02-reading-execution-plans/scripts/01-generate-data.sql)

## Script

| File | What it does |
|---|---|
| [`scripts/01-demo-queries.sql`](scripts/01-demo-queries.sql) | Case A: N+1 loop vs one JOIN (one-row summaries). Case B: `SELECT *` vs a filtered query with an index (Client Statistics + STATISTICS IO). Run everything in one query window. |

## Results (from the author's run)

| Case | Before | After |
|---|---|---|
| A. N+1 query (customer 42) | 48 queries, 8,274 reads, 1,408 ms | 1 query, 370 reads, 29 ms |
| B. Filter in code (pending, June 2026) | 20,015 rows, 538,205 bytes, 91 reads | 37 rows, 1,295 bytes, 2 reads |

In case A the foreign key `TR_ORDER_ITEM.ORDER_ID` has no index on purpose, so every query in the loop scans the items table. The generated data is random, so your numbers may differ slightly.

## Images

| File | Shows |
|---|---|
| `images/01-n-plus-1-summary.png` | Case A before: N+1 loop summary |
| `images/02-n-plus-1-roundtrip.png` | Client Statistics: 99 SELECT statements, 1 server roundtrip |
| `images/03-one-join-summary.png` | Case A after: one JOIN summary |
| `images/04-select-all-reads.png` | Case B before: 20,015 rows, 91 logical reads |
| `images/05-filtered-reads.png` | Case B after: 37 rows, 2 logical reads |
| `images/06-client-statistics.png` | Client Statistics: bytes and packets, before vs after |
