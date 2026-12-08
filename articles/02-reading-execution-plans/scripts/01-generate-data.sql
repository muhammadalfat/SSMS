/*
    Article 02 - Reading Execution Plans in SSMS
    Step 1: generate more data in TEST_DB

    Execution plans only become interesting with enough rows.
    This script adds:
      - 500 customers     (MS_CUSTOMER)
      - 20,000 orders     (TR_ORDER)
      - ~40,000 items     (TR_ORDER_ITEM)

    Requirements: run database/TEST_DB_setup.sql first.
    Safe to re-run: generated rows are removed and recreated.
    The original sample rows (10 customers, 15 orders, 20 items) are kept.
    Runtime: a few seconds.
*/

USE TEST_DB;
GO

SET NOCOUNT ON;

/* ---------- Remove previously generated rows ---------- */
DELETE FROM dbo.TR_ORDER_ITEM WHERE ORDER_ITEM_ID > 20;
DELETE FROM dbo.TR_ORDER      WHERE ORDER_ID      > 15;
DELETE FROM dbo.MS_CUSTOMER   WHERE CUSTOMER_ID   > 10;

DBCC CHECKIDENT ('dbo.MS_CUSTOMER',   RESEED, 10) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.TR_ORDER',      RESEED, 15) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dbo.TR_ORDER_ITEM', RESEED, 20) WITH NO_INFOMSGS;
GO

/* ---------- 500 customers (IDs 11 - 510) ---------- */
WITH N AS
(
    SELECT TOP (500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.MS_CUSTOMER (FIRST_NAME, LAST_NAME, EMAIL, COUNTRY, CREATED_AT)
SELECT
    N'User',
    N'#' + CAST(n AS NVARCHAR(10)),
    N'user' + RIGHT(N'00000' + CAST(n AS NVARCHAR(10)), 5) + N'@example.com',
    CHOOSE(n % 6 + 1, N'Indonesia', N'Japan', N'Singapore', N'Malaysia', N'USA', N'UK'),
    DATEADD(DAY, n % 365, '2025-01-01')
FROM N;
GO

/* ---------- 20,000 orders across 2025-2026 ---------- */
WITH N AS
(
    SELECT TOP (20000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.TR_ORDER (CUSTOMER_ID, ORDER_DATE, STATUS)
SELECT
    1 + ABS(CHECKSUM(NEWID())) % 510,
    DATEADD(MINUTE, ABS(CHECKSUM(NEWID())) % (60 * 24 * 730), '2025-01-01'),
    CASE
        WHEN n % 20 = 0 THEN N'CANCELLED'   -- 5%
        WHEN n % 10 = 0 THEN N'PENDING'     -- 5%
        ELSE N'PAID'                        -- 90%
    END
FROM N;
GO

/* ---------- 1 to 3 items per generated order ---------- */
INSERT INTO dbo.TR_ORDER_ITEM (ORDER_ID, GAME_ID, QUANTITY, UNIT_PRICE)
SELECT
    o.ORDER_ID,
    g.GAME_ID,
    1 + (o.ORDER_ID + v.k) % 2,
    g.PRICE
FROM dbo.TR_ORDER AS o
CROSS APPLY
(
    SELECT TOP (1 + o.ORDER_ID % 3) t.k
    FROM (VALUES (1), (2), (3)) AS t(k)
    ORDER BY t.k
) AS v
JOIN dbo.MS_GAME AS g
    ON g.GAME_ID = 1 + (o.ORDER_ID * 7 + v.k * 3) % 10
WHERE o.ORDER_ID > 15;
GO

/* ---------- Refresh statistics so plans use the new row counts ---------- */
UPDATE STATISTICS dbo.MS_CUSTOMER   WITH FULLSCAN;
UPDATE STATISTICS dbo.TR_ORDER      WITH FULLSCAN;
UPDATE STATISTICS dbo.TR_ORDER_ITEM WITH FULLSCAN;
GO

/* ---------- Quick check ---------- */
SELECT 'MS_CUSTOMER'   AS TABLE_NAME, COUNT(*) AS ROW_CNT FROM dbo.MS_CUSTOMER
UNION ALL SELECT 'MS_GAME',       COUNT(*) FROM dbo.MS_GAME
UNION ALL SELECT 'TR_ORDER',      COUNT(*) FROM dbo.TR_ORDER
UNION ALL SELECT 'TR_ORDER_ITEM', COUNT(*) FROM dbo.TR_ORDER_ITEM;
GO
