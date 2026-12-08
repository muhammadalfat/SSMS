/*
    Article 03 - Reading JOINs in Execution Plans
    Demo queries

    Requirements:
      1. database/TEST_DB_setup.sql
      2. articles/02-reading-execution-plans/scripts/01-generate-data.sql
         (about 20,000 orders and 40,000 order items)

    The story: TR_ORDER_ITEM.ORDER_ID is a foreign key, but SQL Server
    does NOT create an index for a foreign key automatically.

    How to run:
      - Press Ctrl+M to turn on "Include Actual Execution Plan".
      - Run the SETUP block once.
      - Run ONE query at a time: highlight it, then press F5.
      - Order matters: run both BEFORE queries, then the FIX,
        then both AFTER queries.
    Safe to re-run: start again from SETUP.
*/

/* =====================================================================
   SETUP
   ===================================================================== */
USE TEST_DB;
GO

-- Stop early if the extra data from article 02 is missing
IF (SELECT COUNT(*) FROM dbo.TR_ORDER_ITEM) < 1000
    RAISERROR('Run the article 02 data script first.', 16, 1);
GO

-- Remove demo indexes from this article and from article 02,
-- so every run starts from the same state
DROP INDEX IF EXISTS IX_TR_ORDER_ITEM_ORDER_ID
    ON dbo.TR_ORDER_ITEM;
DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER;
GO

SET STATISTICS IO ON;
GO


/* =====================================================================
   BEFORE - no index on TR_ORDER_ITEM.ORDER_ID
   ===================================================================== */

-- 1A. Few rows: the items of one customer's orders
--     (expect Hash Match + Clustered Index Scan on TR_ORDER_ITEM)
SELECT o.ORDER_ID, oi.GAME_ID, oi.QUANTITY, oi.UNIT_PRICE
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.CUSTOMER_ID = 42;
GO

-- 2A. Many rows: the items of all cancelled orders (about 5%)
--     (expect Hash Match + Clustered Index Scan on both tables)
SELECT o.ORDER_ID, o.ORDER_DATE, oi.GAME_ID, oi.QUANTITY
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.STATUS = N'CANCELLED';
GO


/* =====================================================================
   FIX - index the foreign key column
   ===================================================================== */
CREATE NONCLUSTERED INDEX IX_TR_ORDER_ITEM_ORDER_ID
    ON dbo.TR_ORDER_ITEM (ORDER_ID)
    INCLUDE (GAME_ID, QUANTITY, UNIT_PRICE);
GO


/* =====================================================================
   AFTER - same queries, same index, different join operators
   ===================================================================== */

-- 1B. Few rows: same as 1A
--     (expect Nested Loops + Index Seek on IX_TR_ORDER_ITEM_ORDER_ID)
--     Also hover over the Index Seek and check
--     "Number of Executions": one seek per order.
SELECT o.ORDER_ID, oi.GAME_ID, oi.QUANTITY, oi.UNIT_PRICE
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.CUSTOMER_ID = 42;
GO

-- 2B. Many rows: same as 2A
--     (expect Merge Join: both inputs are already sorted by ORDER_ID)
SELECT o.ORDER_ID, o.ORDER_DATE, oi.GAME_ID, oi.QUANTITY
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.STATUS = N'CANCELLED';
GO


/* ---------- Turn statistics output off ---------- */
SET STATISTICS IO OFF;
GO

/* ---------- Optional cleanup: remove the demo index ---------- */
-- DROP INDEX IF EXISTS IX_TR_ORDER_ITEM_ORDER_ID
--     ON dbo.TR_ORDER_ITEM;
