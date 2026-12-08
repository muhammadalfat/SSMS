# 01 · Getting Started with SQL Server Management Studio (SSMS)

A practical guide to the essentials of SSMS: connecting to SQL Server, setting up the TEST_DB sample database, exploring Object Explorer, running queries, and useful shortcuts.

- **Read the article:** [dev.to/alfat_dev](https://dev.to/alfat_dev)
- **Sample database:** [`database/TEST_DB_setup.sql`](../../database/TEST_DB_setup.sql)

## Queries used in this article

```sql
USE TEST_DB;
GO

SELECT TOP 10
    ORDER_ID,
    CUSTOMER_NAME,
    ORDER_DATE,
    TOTAL_AMOUNT
FROM dbo.VW_ORDER_SUMMARY
ORDER BY ORDER_DATE DESC;
```

```sql
EXEC dbo.USP_GET_CUSTOMER_ORDERS @CUSTOMER_ID = 1;

SELECT dbo.FN_GET_ORDER_TOTAL(7) AS ORDER_TOTAL;
```

## Images

| File | Shows |
|---|---|
| `images/01-connect-to-server.png` | Connect to Server dialog |
| `images/02-setup-script-result.png` | Row counts after running the setup script |
| `images/03-object-explorer-test-db.png` | TEST_DB in Object Explorer |
| `images/04-object-explorer-tr-order.png` | Columns, keys, and constraints of `dbo.TR_ORDER` |
| `images/05-query-view-result.png` | Results from `VW_ORDER_SUMMARY` |
| `images/06-two-result-sets.png` | Two result grids from running both statements |
