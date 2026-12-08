/*
    Article 02 - Reading Execution Plans in SSMS
    Step 2: demo queries

    Run ONE case at a time: highlight the block, then press F5.
    Before running, press Ctrl+M to turn on "Include Actual Execution Plan".
    After each run, check two places:
      - Execution plan tab : the plan shape
      - Messages tab       : "logical reads" from SET STATISTICS IO
*/

USE TEST_DB;
GO

/* ---------- Reset: remove demo indexes from earlier runs ---------- */
DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE ON dbo.TR_ORDER;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO


/* =====================================================================
   CASE 1 - Scan vs. Seek
   Goal: find PENDING orders in June 2026.
   ===================================================================== */

-- 1A. Before: no index on STATUS (expect a Clustered Index Scan
--     and a green "Missing Index" hint at the top of the plan)
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO

-- 1B. Fix: add an index that matches the WHERE clause
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE);
GO

-- 1C. After: run the same query again (expect an Index Seek)
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO


/* =====================================================================
   CASE 2 - One extra column, index ignored (covering index)
   Same filter, but now we also need CUSTOMER_ID.
   ===================================================================== */

-- 2A. Before: CUSTOMER_ID is not in the index, so every row would
--     need a Key Lookup. Too many lookups -> the optimizer ignores
--     the new index and goes back to a Clustered Index Scan.
SELECT ORDER_ID, ORDER_DATE, CUSTOMER_ID
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO

-- 2B. Fix: rebuild the index with CUSTOMER_ID as an included column
CREATE NONCLUSTERED INDEX IX_TR_ORDER_STATUS_ORDER_DATE
    ON dbo.TR_ORDER (STATUS, ORDER_DATE)
    INCLUDE (CUSTOMER_ID)
    WITH (DROP_EXISTING = ON);
GO

-- 2C. After: run the same query again (expect only an Index Seek)
SELECT ORDER_ID, ORDER_DATE, CUSTOMER_ID
FROM dbo.TR_ORDER
WHERE STATUS = N'PENDING'
  AND ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO


/* =====================================================================
   CASE 3 - Functions on a column (non-SARGable)
   Both queries return the same rows. Run them TOGETHER (highlight both)
   to compare their "Query cost (relative to the batch)".
   ===================================================================== */

-- 3A. Function on ORDER_DATE: the index can't be used for seeking
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE YEAR(ORDER_DATE) = 2026
  AND MONTH(ORDER_DATE) = 6;

-- 3B. Same filter written as a range: Index Seek on IX_TR_ORDER_ORDER_DATE
SELECT ORDER_ID, ORDER_DATE
FROM dbo.TR_ORDER
WHERE ORDER_DATE >= CAST('2026-06-01' AS DATETIME2(0))
  AND ORDER_DATE <  CAST('2026-07-01' AS DATETIME2(0));
GO


/* ---------- Turn statistics output off ---------- */
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* ---------- Optional cleanup: remove the demo index ---------- */
-- DROP INDEX IF EXISTS IX_TR_ORDER_STATUS_ORDER_DATE ON dbo.TR_ORDER;
