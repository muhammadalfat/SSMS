/*
    Article 04 - Database Mistakes in AI-Generated Code
    Demo queries

    Requirements:
      1. database/TEST_DB_setup.sql
      2. articles/02-reading-execution-plans/scripts/01-generate-data.sql
         (about 20,000 orders and 40,000 order items)

    Two mistakes that show up again and again in AI-generated code:
      CASE A - the N+1 query: one query per row inside a loop
      CASE B - fetch everything, filter in the app (SELECT * with
               no WHERE clause)

    The FK column TR_ORDER_ITEM.ORDER_ID has NO index on purpose
    (see article 03). AI-built apps often have both problems at once:
    an N+1 loop on top of an unindexed foreign key.

    How to run:
      - Use ONE query window for everything (#ITEMS lives in the
        session that ran SETUP).
      - Run the SETUP block once.
      - Run each block on its own: highlight it, then press F5.
      - CASE A: no execution plan needed. The last result of each
        block is a one-row summary - screenshot it.
        Note: the loop runs inside SQL Server, so ELAPSED_MS has no
        network time. In a real app every query is also a round trip.
      - CASE B: press Shift+Alt+S ("Include Client Statistics")
        BEFORE running B1, then run B1, the FIX, and B2.
        Each F5 is one "Trial": Trial 1 = B1, 2 = FIX, 3 = B2.
        Screenshot the Client Statistics tab after B2.
    Safe to re-run: start again from SETUP.
*/

/* =====================================================================
   SETUP
   ===================================================================== */
USE TEST_DB;
GO

IF (SELECT COUNT(*) FROM dbo.TR_ORDER_ITEM) < 1000
    RAISERROR('Run the article 02 data script first.', 16, 1);
GO

-- Start without the demo indexes from articles 02 and 03.
-- Without IX_TR_ORDER_ITEM_ORDER_ID, every lookup by ORDER_ID
-- scans the whole TR_ORDER_ITEM table.
DROP INDEX IF EXISTS IX_TR_ORDER_ITEM_ORDER_ID
    ON dbo.TR_ORDER_ITEM;
DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER;
GO

DROP TABLE IF EXISTS #ITEMS;
CREATE TABLE #ITEMS
(
    ORDER_ID   INT,
    GAME_ID    INT,
    QUANTITY   INT,
    UNIT_PRICE DECIMAL(10,2)
);
GO


/* =====================================================================
   CASE A - The N+1 query
   Goal: all items of customer 42's orders.
   ===================================================================== */

-- A1. N+1: one query for the orders, then one query per order.
--     This is what a loop in application code does.
--     With no index on ORDER_ID, each item query is a full scan.
--     (The loop also runs a small TOP (1) seek per order to get
--     the next ID; QUERIES_SENT counts what an app would send.)
TRUNCATE TABLE #ITEMS;

DECLARE @R0 BIGINT, @T0 DATETIME2(3) = SYSDATETIME();
DECLARE @ID INT = 0, @QUERIES INT = 1;   -- 1 = the orders query

SELECT @R0 = logical_reads
FROM sys.dm_exec_requests
WHERE session_id = @@SPID;

WHILE 1 = 1
BEGIN
    SELECT TOP (1) @ID = ORDER_ID
    FROM dbo.TR_ORDER
    WHERE CUSTOMER_ID = 42 AND ORDER_ID > @ID
    ORDER BY ORDER_ID;

    IF @@ROWCOUNT = 0 BREAK;

    INSERT INTO #ITEMS
    SELECT ORDER_ID, GAME_ID, QUANTITY, UNIT_PRICE
    FROM dbo.TR_ORDER_ITEM
    WHERE ORDER_ID = @ID;

    SET @QUERIES += 1;
END;

SELECT
    'A1 - N+1 loop'                    AS APPROACH,
    @QUERIES                           AS QUERIES_SENT,
    (SELECT COUNT(*) FROM #ITEMS)      AS ITEM_ROWS,
    r.logical_reads - @R0              AS LOGICAL_READS,
    DATEDIFF(MILLISECOND, @T0, SYSDATETIME()) AS ELAPSED_MS
FROM sys.dm_exec_requests AS r
WHERE r.session_id = @@SPID;
GO

-- A2. One query with a JOIN: same rows, one round trip.
TRUNCATE TABLE #ITEMS;

DECLARE @R0 BIGINT, @T0 DATETIME2(3) = SYSDATETIME();

SELECT @R0 = logical_reads
FROM sys.dm_exec_requests
WHERE session_id = @@SPID;

INSERT INTO #ITEMS
SELECT oi.ORDER_ID, oi.GAME_ID, oi.QUANTITY, oi.UNIT_PRICE
FROM dbo.TR_ORDER AS o
JOIN dbo.TR_ORDER_ITEM AS oi
    ON oi.ORDER_ID = o.ORDER_ID
WHERE o.CUSTOMER_ID = 42;

SELECT
    'A2 - one JOIN'                    AS APPROACH,
    1                                  AS QUERIES_SENT,
    (SELECT COUNT(*) FROM #ITEMS)      AS ITEM_ROWS,
    r.logical_reads - @R0              AS LOGICAL_READS,
    DATEDIFF(MILLISECOND, @T0, SYSDATETIME()) AS ELAPSED_MS
FROM sys.dm_exec_requests AS r
WHERE r.session_id = @@SPID;
GO


/* =====================================================================
   CASE B - Fetch everything, filter in the app
   Goal: PENDING orders in June 2026.
   Press Shift+Alt+S before B1.
   ===================================================================== */

-- B1. The app loads the whole table and filters it in code.
--     SET STATISTICS IO is in the same batch, so this is Trial 1.
SET STATISTICS IO ON;

SELECT *
FROM dbo.TR_ORDER;
GO

-- FIX: an index that matches the filter
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE)
    INCLUDE (CUSTOMER_ID);
GO

-- B2. Let the database filter, and ask only for needed columns.
SELECT ORDER_ID, ORDER_DATE, CUSTOMER_ID
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO

SET STATISTICS IO OFF;
GO

/* ---------- Cleanup ---------- */
DROP TABLE IF EXISTS #ITEMS;
GO
