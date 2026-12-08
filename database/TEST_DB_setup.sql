/*
    TEST_DB - sample database for the SSMS getting-started article
    Theme : a small online game store (fictional data)
    Target: SQL Server 2016 or newer

    Naming convention:
      - UPPERCASE with underscores
      - Master tables      : MS_ prefix
      - Transaction tables : TR_ prefix

    Objects created (schema: dbo):
      Master tables     : dbo.MS_CUSTOMER, dbo.MS_GAME
      Transaction tables: dbo.TR_ORDER, dbo.TR_ORDER_ITEM
      Indexes           : IX_TR_ORDER_CUSTOMER_ID, IX_TR_ORDER_ORDER_DATE, IX_TR_ORDER_ITEM_GAME_ID
      View              : dbo.VW_ORDER_SUMMARY
      Function          : dbo.FN_GET_ORDER_TOTAL
      Stored procedure  : dbo.USP_GET_CUSTOMER_ORDERS

    Safe to re-run: the database is created only if it does not exist yet.
    The sample objects below are dropped and recreated with fresh sample data.
*/

USE master;
GO

IF DB_ID(N'TEST_DB') IS NULL
    CREATE DATABASE TEST_DB;
GO

USE TEST_DB;
GO

/* ---------- Clean up (only the sample objects created by this script) ---------- */
DROP PROCEDURE IF EXISTS dbo.USP_GET_CUSTOMER_ORDERS;
DROP FUNCTION  IF EXISTS dbo.FN_GET_ORDER_TOTAL;
DROP VIEW      IF EXISTS dbo.VW_ORDER_SUMMARY;
DROP TABLE     IF EXISTS dbo.TR_ORDER_ITEM;
DROP TABLE     IF EXISTS dbo.TR_ORDER;
DROP TABLE     IF EXISTS dbo.MS_GAME;
DROP TABLE     IF EXISTS dbo.MS_CUSTOMER;
GO

/* ---------- Master tables ---------- */
CREATE TABLE dbo.MS_CUSTOMER
(
    CUSTOMER_ID INT IDENTITY(1,1) NOT NULL,
    FIRST_NAME  NVARCHAR(50)      NOT NULL,
    LAST_NAME   NVARCHAR(50)      NOT NULL,
    EMAIL       NVARCHAR(100)     NOT NULL,
    COUNTRY     NVARCHAR(50)      NOT NULL,
    CREATED_AT  DATETIME2(0)      NOT NULL CONSTRAINT DF_MS_CUSTOMER_CREATED_AT DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_MS_CUSTOMER PRIMARY KEY (CUSTOMER_ID),
    CONSTRAINT UQ_MS_CUSTOMER_EMAIL UNIQUE (EMAIL)
);
GO

CREATE TABLE dbo.MS_GAME
(
    GAME_ID      INT IDENTITY(1,1) NOT NULL,
    TITLE        NVARCHAR(100)     NOT NULL,
    GENRE        NVARCHAR(30)      NOT NULL,
    PLATFORM     NVARCHAR(20)      NOT NULL,
    PRICE        DECIMAL(10,2)     NOT NULL,
    RELEASE_DATE DATE              NOT NULL,
    CONSTRAINT PK_MS_GAME PRIMARY KEY (GAME_ID),
    CONSTRAINT CK_MS_GAME_PRICE CHECK (PRICE >= 0)
);
GO

/* ---------- Transaction tables ---------- */
CREATE TABLE dbo.TR_ORDER
(
    ORDER_ID    INT IDENTITY(1,1) NOT NULL,
    CUSTOMER_ID INT               NOT NULL,
    ORDER_DATE  DATETIME2(0)      NOT NULL,
    STATUS      NVARCHAR(20)      NOT NULL CONSTRAINT DF_TR_ORDER_STATUS DEFAULT (N'PENDING'),
    CONSTRAINT PK_TR_ORDER PRIMARY KEY (ORDER_ID),
    CONSTRAINT FK_TR_ORDER_MS_CUSTOMER FOREIGN KEY (CUSTOMER_ID) REFERENCES dbo.MS_CUSTOMER (CUSTOMER_ID),
    CONSTRAINT CK_TR_ORDER_STATUS CHECK (STATUS IN (N'PENDING', N'PAID', N'CANCELLED'))
);
GO

CREATE TABLE dbo.TR_ORDER_ITEM
(
    ORDER_ITEM_ID INT IDENTITY(1,1) NOT NULL,
    ORDER_ID      INT               NOT NULL,
    GAME_ID       INT               NOT NULL,
    QUANTITY      INT               NOT NULL,
    UNIT_PRICE    DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_TR_ORDER_ITEM PRIMARY KEY (ORDER_ITEM_ID),
    CONSTRAINT FK_TR_ORDER_ITEM_TR_ORDER FOREIGN KEY (ORDER_ID) REFERENCES dbo.TR_ORDER (ORDER_ID),
    CONSTRAINT FK_TR_ORDER_ITEM_MS_GAME  FOREIGN KEY (GAME_ID)  REFERENCES dbo.MS_GAME (GAME_ID),
    CONSTRAINT CK_TR_ORDER_ITEM_QUANTITY CHECK (QUANTITY > 0)
);
GO

/* ---------- Indexes ---------- */
CREATE NONCLUSTERED INDEX IX_TR_ORDER_CUSTOMER_ID  ON dbo.TR_ORDER (CUSTOMER_ID);
CREATE NONCLUSTERED INDEX IX_TR_ORDER_ORDER_DATE   ON dbo.TR_ORDER (ORDER_DATE);
CREATE NONCLUSTERED INDEX IX_TR_ORDER_ITEM_GAME_ID ON dbo.TR_ORDER_ITEM (GAME_ID);
GO

/* ---------- Sample data: master ---------- */
INSERT INTO dbo.MS_CUSTOMER (FIRST_NAME, LAST_NAME, EMAIL, COUNTRY, CREATED_AT)
VALUES
    (N'Andi',   N'Pratama', N'andi.pratama@example.com', N'Indonesia',   '2026-01-05 10:15:00'),
    (N'Siti',   N'Rahma',   N'siti.rahma@example.com',   N'Indonesia',   '2026-01-18 19:42:00'),
    (N'Kenji',  N'Tanaka',  N'kenji.tanaka@example.com', N'Japan',       '2026-02-02 08:30:00'),
    (N'Mei',    N'Lin',     N'mei.lin@example.com',      N'Singapore',   '2026-02-20 21:05:00'),
    (N'Aiman',  N'Hakim',   N'aiman.hakim@example.com',  N'Malaysia',    '2026-03-11 13:50:00'),
    (N'Emily',  N'Carter',  N'emily.carter@example.com', N'USA',         '2026-03-29 16:20:00'),
    (N'Lucas',  N'Moreau',  N'lucas.moreau@example.com', N'France',      '2026-04-14 11:00:00'),
    (N'Budi',   N'Santoso', N'budi.santoso@example.com', N'Indonesia',   '2026-05-03 20:10:00'),
    (N'Hana',   N'Kim',     N'hana.kim@example.com',     N'South Korea', '2026-05-27 09:45:00'),
    (N'Oliver', N'Smith',   N'oliver.smith@example.com', N'UK',          '2026-06-08 18:35:00');
GO

INSERT INTO dbo.MS_GAME (TITLE, GENRE, PLATFORM, PRICE, RELEASE_DATE)
VALUES
    (N'Starfall Odyssey',     N'RPG',        N'PC',          59.99, '2025-11-14'),
    (N'Iron Valley Racing',   N'Racing',     N'PlayStation', 49.99, '2025-08-22'),
    (N'Shadow Tactics Arena', N'Strategy',   N'PC',          29.99, '2024-03-10'),
    (N'Pixel Farm Stories',   N'Simulation', N'Switch',      24.99, '2023-09-01'),
    (N'Neon Strike',          N'Shooter',    N'Xbox',        69.99, '2026-02-28'),
    (N'Dungeon Cartographer', N'RPG',        N'PC',          19.99, '2022-06-17'),
    (N'Ocean Drift Online',   N'MMO',        N'PC',           0.00, '2024-12-05'),
    (N'Kingdoms of Ash',      N'Strategy',   N'PlayStation', 39.99, '2025-04-30'),
    (N'Turbo Kart Mayhem',    N'Racing',     N'Switch',      44.99, '2025-10-10'),
    (N'Last Signal',          N'Horror',     N'PC',          34.99, '2026-05-15');
GO

/* ---------- Sample data: transactions ---------- */
INSERT INTO dbo.TR_ORDER (CUSTOMER_ID, ORDER_DATE, STATUS)
VALUES
    (1,  '2026-01-06 20:30:00', N'PAID'),
    (2,  '2026-01-19 21:10:00', N'PAID'),
    (1,  '2026-02-14 19:55:00', N'PAID'),
    (3,  '2026-02-03 07:45:00', N'PAID'),
    (4,  '2026-02-21 22:15:00', N'CANCELLED'),
    (5,  '2026-03-12 14:05:00', N'PAID'),
    (6,  '2026-03-30 17:40:00', N'PAID'),
    (3,  '2026-04-02 08:20:00', N'PAID'),
    (7,  '2026-04-15 12:10:00', N'PENDING'),
    (8,  '2026-05-04 20:50:00', N'PAID'),
    (9,  '2026-05-28 10:30:00', N'PAID'),
    (2,  '2026-06-01 19:25:00', N'PAID'),
    (10, '2026-06-09 19:00:00', N'PAID'),
    (8,  '2026-06-20 21:35:00', N'PENDING'),
    (4,  '2026-07-02 23:05:00', N'PAID');
GO

INSERT INTO dbo.TR_ORDER_ITEM (ORDER_ID, GAME_ID, QUANTITY, UNIT_PRICE)
VALUES
    (1,  1,  1, 59.99),
    (1,  6,  1, 19.99),
    (2,  4,  1, 24.99),
    (3,  3,  1, 29.99),
    (4,  2,  1, 49.99),
    (4,  9,  1, 44.99),
    (5,  5,  1, 69.99),
    (6,  8,  1, 39.99),
    (7,  1,  1, 59.99),
    (7,  3,  2, 29.99),
    (8,  5,  1, 69.99),
    (9,  7,  1,  0.00),
    (10, 10, 1, 34.99),
    (10, 4,  1, 24.99),
    (11, 9,  1, 44.99),
    (12, 6,  1, 19.99),
    (13, 1,  1, 59.99),
    (13, 8,  1, 39.99),
    (14, 2,  1, 49.99),
    (15, 10, 1, 34.99);
GO

/* ---------- View ---------- */
CREATE VIEW dbo.VW_ORDER_SUMMARY
AS
SELECT
    o.ORDER_ID,
    c.FIRST_NAME + N' ' + c.LAST_NAME AS CUSTOMER_NAME,
    c.COUNTRY,
    o.ORDER_DATE,
    o.STATUS,
    SUM(oi.QUANTITY)                 AS TOTAL_ITEMS,
    SUM(oi.QUANTITY * oi.UNIT_PRICE) AS TOTAL_AMOUNT
FROM dbo.TR_ORDER AS o
JOIN dbo.MS_CUSTOMER   AS c  ON c.CUSTOMER_ID = o.CUSTOMER_ID
JOIN dbo.TR_ORDER_ITEM AS oi ON oi.ORDER_ID   = o.ORDER_ID
GROUP BY
    o.ORDER_ID, c.FIRST_NAME, c.LAST_NAME, c.COUNTRY, o.ORDER_DATE, o.STATUS;
GO

/* ---------- Scalar function ---------- */
CREATE FUNCTION dbo.FN_GET_ORDER_TOTAL (@ORDER_ID INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @TOTAL DECIMAL(12,2);

    SELECT @TOTAL = SUM(QUANTITY * UNIT_PRICE)
    FROM dbo.TR_ORDER_ITEM
    WHERE ORDER_ID = @ORDER_ID;

    RETURN ISNULL(@TOTAL, 0);
END;
GO

/* ---------- Stored procedure ---------- */
CREATE PROCEDURE dbo.USP_GET_CUSTOMER_ORDERS
    @CUSTOMER_ID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        o.ORDER_ID,
        o.ORDER_DATE,
        o.STATUS,
        g.TITLE,
        oi.QUANTITY,
        oi.UNIT_PRICE
    FROM dbo.TR_ORDER AS o
    JOIN dbo.TR_ORDER_ITEM AS oi ON oi.ORDER_ID = o.ORDER_ID
    JOIN dbo.MS_GAME       AS g  ON g.GAME_ID   = oi.GAME_ID
    WHERE o.CUSTOMER_ID = @CUSTOMER_ID
    ORDER BY o.ORDER_DATE DESC;
END;
GO

/* ---------- Quick check ---------- */
SELECT 'MS_CUSTOMER'   AS TABLE_NAME, COUNT(*) AS ROW_CNT FROM dbo.MS_CUSTOMER
UNION ALL SELECT 'MS_GAME',       COUNT(*) FROM dbo.MS_GAME
UNION ALL SELECT 'TR_ORDER',      COUNT(*) FROM dbo.TR_ORDER
UNION ALL SELECT 'TR_ORDER_ITEM', COUNT(*) FROM dbo.TR_ORDER_ITEM;
GO
