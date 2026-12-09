# SQL Server Management Studio (SSMS) Tutorials

Companion repository for my SQL Server article series on [dev.to](https://dev.to/alfat_dev). Each article uses the same sample database, **TEST_DB**, so you can follow along on your own machine.

## Articles

| # | Article | Folder |
|---|---|---|
| 01 | Getting Started with SQL Server Management Studio (SSMS): A Practical Guide for Developers | [`articles/01-getting-started-with-ssms`](articles/01-getting-started-with-ssms) |
| 02 | Reading Execution Plans in SSMS: 3 Before-and-After Fixes | [`articles/02-reading-execution-plans`](articles/02-reading-execution-plans) |
| 03 | Reading JOINs in SSMS Execution Plans: Nested Loops, Hash Match, and Merge Join | [`articles/03-reading-joins-in-execution-plans`](articles/03-reading-joins-in-execution-plans) |
| 04 | 2 Database Mistakes in AI-Generated Code, Measured in SSMS | [`articles/04-database-mistakes-in-ai-generated-code`](articles/04-database-mistakes-in-ai-generated-code) |

## Repository structure

```
.
├── README.md
├── database/
│   └── TEST_DB_setup.sql          # sample database used in every article
└── articles/
    ├── 01-getting-started-with-ssms/
    │   ├── README.md
    │   └── images/                # screenshots used in the article
    ├── 02-reading-execution-plans/
    │   ├── README.md
    │   ├── images/
    │   └── scripts/               # extra SQL used only by this article
    ├── 03-reading-joins-in-execution-plans/
    │   ├── README.md
    │   ├── images/
    │   └── scripts/
    └── 04-database-mistakes-in-ai-generated-code/
        ├── README.md
        ├── images/
        └── scripts/
```

## Sample database: TEST_DB

`database/TEST_DB_setup.sql` creates a small online game store database. All data is fictional.

| Type | Objects |
|---|---|
| Master tables | `MS_CUSTOMER`, `MS_GAME` |
| Transaction tables | `TR_ORDER`, `TR_ORDER_ITEM` |
| View | `VW_ORDER_SUMMARY` |
| Function | `FN_GET_ORDER_TOTAL` |
| Stored procedure | `USP_GET_CUSTOMER_ORDERS` |

Naming convention: UPPERCASE with underscores, `MS_` prefix for master tables, `TR_` prefix for transaction tables.

### How to use

1. Open SSMS and connect to your SQL Server instance (SQL Server 2016 or newer).
2. Click **New Query**, then open or paste `database/TEST_DB_setup.sql`.
3. Press **F5** to run it.
4. The last result shows the row count of each table: 10, 10, 15, and 20 rows.

The script is safe to re-run: it creates `TEST_DB` only if it doesn't exist, then recreates the sample objects with fresh data.
