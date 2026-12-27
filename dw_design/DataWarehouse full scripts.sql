-- SCRIPT 1: Create database DW_FraudEcommerce 
USE master;
GO

IF DB_ID(N'DW_FraudEcommerce') IS NULL
    CREATE DATABASE DW_FraudEcommerce;
GO


ALTER DATABASE DW_FraudEcommerce SET RECOVERY SIMPLE;
GO

USE DW_FraudEcommerce;
GO

IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg AUTHORIZATION dbo');
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw AUTHORIZATION dbo');
GO

SELECT name AS SchemaName FROM sys.schemas WHERE name IN (N'stg', N'dw') ORDER BY name;
GO

-- SCRIPT 2: Staging tables creation
USE DW_FraudEcommerce;
GO

DROP TABLE IF EXISTS stg.EtlAudit;
DROP TABLE IF EXISTS stg.Fraud_Data_Reject;
DROP TABLE IF EXISTS stg.CountryNameMapping;
DROP TABLE IF EXISTS stg.IpAddress_to_Country;
DROP TABLE IF EXISTS stg.Fraud_Data;
GO

CREATE TABLE stg.Fraud_Data (
    StageRowID     INT IDENTITY(1,1) NOT NULL
                   CONSTRAINT PK_stg_Fraud_Data PRIMARY KEY CLUSTERED,  -- technical row number
    user_id        VARCHAR(50) NULL,
    signup_time    VARCHAR(50) NULL,
    purchase_time  VARCHAR(50) NULL,
    purchase_value VARCHAR(50) NULL,
    device_id      VARCHAR(50) NULL,
    source         VARCHAR(50) NULL,
    browser        VARCHAR(50) NULL,
    sex            VARCHAR(50) NULL,
    age            VARCHAR(50) NULL,
    ip_address     VARCHAR(50) NULL,
    class          VARCHAR(50) NULL,
    LoadDateTime   DATETIME2(0) NOT NULL
                   CONSTRAINT DF_stg_Fraud_Data_LoadDateTime DEFAULT (SYSDATETIME())
);
GO

CREATE TABLE stg.IpAddress_to_Country (
    StageRowID             INT IDENTITY(1,1) NOT NULL
                           CONSTRAINT PK_stg_IpAddress_to_Country PRIMARY KEY CLUSTERED,
    lower_bound_ip_address VARCHAR(50)  NULL,   -- text on purpose: 12 values look like 1.024e+09
    upper_bound_ip_address VARCHAR(50)  NULL,
    country                VARCHAR(100) NULL,
    LoadDateTime           DATETIME2(0) NOT NULL
                           CONSTRAINT DF_stg_IpAddress_to_Country_LoadDateTime DEFAULT (SYSDATETIME())
);
GO

CREATE TABLE stg.CountryNameMapping (
    SourceCountryName   VARCHAR(100) NOT NULL
                        CONSTRAINT PK_stg_CountryNameMapping PRIMARY KEY CLUSTERED,
    StandardCountryName VARCHAR(100) NOT NULL
);
GO


INSERT INTO stg.CountryNameMapping (SourceCountryName, StandardCountryName) VALUES
 ('Taiwan; Republic of China (ROC)', 'Taiwan'),
 ('Iran (ISLAMIC Republic Of)',      'Iran'),
 ('Croatia (LOCAL Name: Hrvatska)',  'Croatia'),
 ('Slovakia (SLOVAK Republic)',      'Slovakia'),
 ('Holy See (VATICAN City State)',   'Holy See (Vatican City State)'),
 ('Virgin Islands (BRITISH)',        'British Virgin Islands'),
 ('Virgin Islands (U.S.)',           'U.S. Virgin Islands'),
 ('Bonaire; Sint Eustatius; Saba',   'Bonaire, Sint Eustatius and Saba');
GO

CREATE TABLE stg.Fraud_Data_Reject (
    RejectID        INT IDENTITY(1,1) NOT NULL
                    CONSTRAINT PK_stg_Fraud_Data_Reject PRIMARY KEY CLUSTERED,
    RejectReason    VARCHAR(200) NOT NULL,     
    SourceStageRowID INT NULL,                 
    user_id         VARCHAR(50) NULL,
    signup_time     VARCHAR(50) NULL,
    purchase_time   VARCHAR(50) NULL,
    purchase_value  VARCHAR(50) NULL,
    device_id       VARCHAR(50) NULL,
    source          VARCHAR(50) NULL,
    browser         VARCHAR(50) NULL,
    sex             VARCHAR(50) NULL,
    age             VARCHAR(50) NULL,
    ip_address      VARCHAR(50) NULL,
    class           VARCHAR(50) NULL,
    RejectDateTime  DATETIME2(0) NOT NULL
                    CONSTRAINT DF_stg_Fraud_Data_Reject_RejectDateTime DEFAULT (SYSDATETIME())
);
GO

CREATE TABLE stg.EtlAudit (
    AuditID      INT IDENTITY(1,1) NOT NULL
                 CONSTRAINT PK_stg_EtlAudit PRIMARY KEY CLUSTERED,
    PackageName  VARCHAR(100) NOT NULL,
    TargetTable  VARCHAR(128) NOT NULL,
    RowsRead     INT NOT NULL,
    RowsLoaded   INT NOT NULL,
    RowsRejected INT NOT NULL,
    RunStartTime DATETIME2(0) NOT NULL
                 CONSTRAINT DF_stg_EtlAudit_RunStartTime DEFAULT (SYSDATETIME()),
    RunEndTime   DATETIME2(0) NULL
);
GO

SELECT name AS StagingTable FROM sys.tables WHERE SCHEMA_NAME(schema_id) = N'stg' ORDER BY name;
GO

-- SCRIPT 3: Six dimension tables creation
USE DW_FraudEcommerce;
GO

DROP TABLE IF EXISTS dw.FactPurchase;
DROP TABLE IF EXISTS dw.DimDate;
DROP TABLE IF EXISTS dw.DimTime;
DROP TABLE IF EXISTS dw.DimDevice;
DROP TABLE IF EXISTS dw.DimCountry;
DROP TABLE IF EXISTS dw.DimChannel;
DROP TABLE IF EXISTS dw.DimDemographics;
GO

CREATE TABLE dw.DimDate (
    DateKey          INT          IDENTITY(1,1) NOT NULL,  -- surrogate key
    FullDate         DATE         NOT NULL,                -- natural key (UNIQUE)
    DayOfMonth       TINYINT      NOT NULL,                -- 1-31
    DayOfWeekNumber  TINYINT      NOT NULL,                -- Monday = 1 ... Sunday = 7
    DayName          VARCHAR(9)   NOT NULL,
    IsWeekend        BIT          NOT NULL,
    WeekStartDate    DATE         NOT NULL,                -- the Monday of that week
    WeekOfYear       TINYINT      NOT NULL,                -- week 1 = week containing 1 January
    YearWeek         VARCHAR(8)   NOT NULL,                -- e.g. 2015-W01
    MonthNumber      TINYINT      NOT NULL,
    MonthName        VARCHAR(9)   NOT NULL,
    YearMonth        VARCHAR(7)   NOT NULL,                -- e.g. 2015-03
    CalendarQuarter  TINYINT      NOT NULL,                -- 1-4
    CalendarYear     SMALLINT     NOT NULL
);
GO

CREATE TABLE dw.DimTime (
    TimeKey       INT         IDENTITY(1,1) NOT NULL,      -- surrogate key
    HourOfDay     TINYINT     NOT NULL,                    -- natural key 0-23 (UNIQUE)
    HourLabel     VARCHAR(7)  NOT NULL,                    -- e.g. 14:00
    DayPart       VARCHAR(10) NOT NULL,                    -- Night / Morning / Afternoon / Evening
    DayPartOrder  TINYINT     NOT NULL                     -- 1-4, to sort DayPart correctly in Power BI
);
GO

CREATE TABLE dw.DimDevice (
    DeviceKey       INT         IDENTITY(1,1) NOT NULL,    -- surrogate key
    DeviceID        VARCHAR(13) NOT NULL,                  -- natural key (device_id), UNIQUE
    AccountCount    INT         NOT NULL,                  -- DERIVED SNAPSHOT: distinct user_id on this device
    IsSharedDevice  BIT         NOT NULL,                  -- DERIVED SNAPSHOT: 1 if AccountCount > 1
    SharingBand     VARCHAR(25) NOT NULL                   -- DERIVED SNAPSHOT: Single / 2 / 3+ accounts
);
GO

CREATE TABLE dw.DimCountry (
    CountryKey         INT          IDENTITY(1,1) NOT NULL,  -- surrogate key (Unknown = -1)
    CountryName        VARCHAR(100) NOT NULL,                -- standardized name, natural key (UNIQUE)
    CountryNameSource  VARCHAR(100) NOT NULL                 -- name exactly as in the IP range file
);
GO

CREATE TABLE dw.DimChannel (
    ChannelKey  INT         IDENTITY(1,1) NOT NULL,        -- surrogate key
    Source      VARCHAR(20) NOT NULL,                      -- Ads / Direct / SEO
    Browser     VARCHAR(20) NOT NULL                       -- Chrome / Firefox / Internet Explorer / Opera / Safari
);
GO

CREATE TABLE dw.DimDemographics (
    DemographicsKey  INT         IDENTITY(1,1) NOT NULL,   -- surrogate key
    SexCode          CHAR(1)     NOT NULL,                 -- M / F / U (Unknown)
    SexLabel         VARCHAR(10) NOT NULL,                 -- Male / Female / Unknown
    Age              TINYINT     NOT NULL,                 -- age in years (0 only for the Unknown member)
    AgeBand          VARCHAR(10) NOT NULL                  -- 18-24, 25-34, 35-44, 45-54, 55+, Unknown
);
GO

SELECT name AS DimensionTable FROM sys.tables WHERE SCHEMA_NAME(schema_id) = N'dw' ORDER BY name;
GO

-- SCRIPT 4: Fact table FactPurchase creation
USE DW_FraudEcommerce;
GO

DROP TABLE IF EXISTS dw.FactPurchase;
GO

CREATE TABLE dw.FactPurchase (
    PurchaseKey        INT IDENTITY(1,1) NOT NULL,           -- surrogate key of the fact row
    DateKey            INT NOT NULL CONSTRAINT DF_FactPurchase_DateKey         DEFAULT (-1),
    TimeKey            INT NOT NULL CONSTRAINT DF_FactPurchase_TimeKey         DEFAULT (-1),
    DeviceKey          INT NOT NULL CONSTRAINT DF_FactPurchase_DeviceKey       DEFAULT (-1),
    CountryKey         INT NOT NULL CONSTRAINT DF_FactPurchase_CountryKey      DEFAULT (-1),
    ChannelKey         INT NOT NULL CONSTRAINT DF_FactPurchase_ChannelKey      DEFAULT (-1),
    DemographicsKey    INT NOT NULL CONSTRAINT DF_FactPurchase_DemographicsKey DEFAULT (-1),
    UserID             INT NOT NULL,                         -- source user_id (business identifier of the purchase)
    PurchaseValue      DECIMAL(10,2) NOT NULL,               -- additive
    IsFraud            TINYINT       NOT NULL,               -- additive flag: SUM = number of fraud purchases
    IsEarlyPurchase    TINYINT       NOT NULL,               -- additive flag: 1 if SecondsToPurchase <= 3600
    SecondsToPurchase  INT           NOT NULL                -- NON-additive: use AVG / MIN / MAX / median only
);
GO

SELECT c.column_id AS Pos, c.name AS ColumnName, TYPE_NAME(c.user_type_id) AS DataType,
       c.is_nullable AS IsNullable
FROM sys.columns c WHERE c.object_id = OBJECT_ID(N'dw.FactPurchase') ORDER BY c.column_id;
GO

--Script 5: Populate dimensions
USE DW_FraudEcommerce;
GO

IF NOT EXISTS (SELECT 1 FROM dw.DimDate WHERE DateKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimDate ON;

    INSERT INTO dw.DimDate (
        DateKey, FullDate, DayOfMonth, DayOfWeekNumber, DayName,
        IsWeekend, WeekStartDate, WeekOfYear, YearWeek,
        MonthNumber, MonthName, YearMonth, CalendarQuarter, CalendarYear
    )
    VALUES (
        -1, '19000101', 0, 0, 'Unknown', 0,
        '19000101', 0, 'Unknown', 0, 'Unknown',
        'Unknown', 0, 1900
    );

    SET IDENTITY_INSERT dw.DimDate OFF;
END;

IF NOT EXISTS (SELECT 1 FROM dw.DimTime WHERE TimeKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimTime ON;

    INSERT INTO dw.DimTime (
        TimeKey, HourOfDay, HourLabel, DayPart, DayPartOrder
    )
    VALUES (-1, 99, 'Unknown', 'Unknown', 5);

    SET IDENTITY_INSERT dw.DimTime OFF;
END;

IF NOT EXISTS (SELECT 1 FROM dw.DimDevice WHERE DeviceKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimDevice ON;

    INSERT INTO dw.DimDevice (
        DeviceKey, DeviceID, AccountCount, IsSharedDevice, SharingBand
    )
    VALUES (-1, 'UNKNOWN', 0, 0, 'Unknown');

    SET IDENTITY_INSERT dw.DimDevice OFF;
END;

IF NOT EXISTS (SELECT 1 FROM dw.DimCountry WHERE CountryKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimCountry ON;

    INSERT INTO dw.DimCountry (
        CountryKey, CountryName, CountryNameSource
    )
    VALUES (-1, 'Unknown', 'Unknown');

    SET IDENTITY_INSERT dw.DimCountry OFF;
END;

IF NOT EXISTS (SELECT 1 FROM dw.DimChannel WHERE ChannelKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimChannel ON;

    INSERT INTO dw.DimChannel (
        ChannelKey, Source, Browser
    )
    VALUES (-1, 'Unknown', 'Unknown');

    SET IDENTITY_INSERT dw.DimChannel OFF;
END;

IF NOT EXISTS (SELECT 1 FROM dw.DimDemographics WHERE DemographicsKey = -1)
BEGIN
    SET IDENTITY_INSERT dw.DimDemographics ON;

    INSERT INTO dw.DimDemographics (
        DemographicsKey, SexCode, SexLabel, Age, AgeBand
    )
    VALUES (-1, 'U', 'Unknown', 0, 'Unknown');

    SET IDENTITY_INSERT dw.DimDemographics OFF;
END;
GO

;WITH n AS (
    SELECT TOP (365)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
),
d AS (
    SELECT DATEADD(DAY, n.i, CAST('20150101' AS DATE)) AS FullDate
    FROM n
)
INSERT INTO dw.DimDate (
    FullDate, DayOfMonth, DayOfWeekNumber, DayName, IsWeekend,
    WeekStartDate, WeekOfYear, YearWeek, MonthNumber, MonthName,
    YearMonth, CalendarQuarter, CalendarYear
)
SELECT TOP (365)
    d.FullDate,
    DAY(d.FullDate),
    x.dow,
    CHOOSE(
        x.dow,
        'Monday', 'Tuesday', 'Wednesday', 'Thursday',
        'Friday', 'Saturday', 'Sunday'
    ),
    CASE WHEN x.dow IN (6, 7) THEN 1 ELSE 0 END,
    x.wkstart,
    DATEDIFF(DAY, x.wk1start, x.wkstart) / 7 + 1,
    CONCAT(
        YEAR(d.FullDate),
        '-W',
        RIGHT(CONCAT('0', DATEDIFF(DAY, x.wk1start, x.wkstart) / 7 + 1), 2)
    ),
    MONTH(d.FullDate),
    CHOOSE(
        MONTH(d.FullDate),
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
    ),
    CONVERT(VARCHAR(7), d.FullDate, 120),
    DATEPART(QUARTER, d.FullDate),
    YEAR(d.FullDate)
FROM d
CROSS APPLY (
    SELECT DATEDIFF(
        DAY, CAST('19000101' AS DATE), d.FullDate
    ) % 7 + 1 AS dow
) a
CROSS APPLY (
    SELECT
        a.dow,
        DATEADD(DAY, 1 - a.dow, d.FullDate) AS wkstart,
        DATEADD(
            DAY,
            -(DATEDIFF(
                DAY,
                CAST('19000101' AS DATE),
                DATEFROMPARTS(YEAR(d.FullDate), 1, 1)
            ) % 7),
            DATEFROMPARTS(YEAR(d.FullDate), 1, 1)
        ) AS wk1start
) x
WHERE NOT EXISTS (
    SELECT 1
    FROM dw.DimDate e
    WHERE e.FullDate = d.FullDate
)
ORDER BY d.FullDate;
GO

INSERT INTO dw.DimTime (
    HourOfDay, HourLabel, DayPart, DayPartOrder
)
SELECT TOP (24)
    h.hr,
    RIGHT(CONCAT('0', h.hr), 2) + ':00',
    CASE
        WHEN h.hr < 6 THEN 'Night'
        WHEN h.hr < 12 THEN 'Morning'
        WHEN h.hr < 18 THEN 'Afternoon'
        ELSE 'Evening'
    END,
    CASE
        WHEN h.hr < 6 THEN 1
        WHEN h.hr < 12 THEN 2
        WHEN h.hr < 18 THEN 3
        ELSE 4
    END
FROM (
    VALUES
        (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),
        (12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23)
) h(hr)
WHERE NOT EXISTS (
    SELECT 1
    FROM dw.DimTime t
    WHERE t.HourOfDay = h.hr
)
ORDER BY h.hr;
GO

SELECT 'DimDate' AS DimensionName, COUNT(*) AS RowCnt
FROM dw.DimDate

UNION ALL

SELECT 'DimTime', COUNT(*)
FROM dw.DimTime

UNION ALL

SELECT 'DimDevice', COUNT(*)
FROM dw.DimDevice

UNION ALL

SELECT 'DimCountry', COUNT(*)
FROM dw.DimCountry

UNION ALL

SELECT 'DimChannel', COUNT(*)
FROM dw.DimChannel

UNION ALL

SELECT 'DimDemographics', COUNT(*)
FROM dw.DimDemographics;
GO

-- SCRIPT 6: Constraints (primary keys, unique keys, checks, foreign keys)
USE DW_FraudEcommerce;
GO
IF OBJECT_ID(N'dw.PK_DimDate', N'PK') IS NULL
    ALTER TABLE dw.DimDate ADD CONSTRAINT PK_DimDate PRIMARY KEY CLUSTERED (DateKey);
IF OBJECT_ID(N'dw.PK_DimTime', N'PK') IS NULL
    ALTER TABLE dw.DimTime ADD CONSTRAINT PK_DimTime PRIMARY KEY CLUSTERED (TimeKey);
IF OBJECT_ID(N'dw.PK_DimDevice', N'PK') IS NULL
    ALTER TABLE dw.DimDevice ADD CONSTRAINT PK_DimDevice PRIMARY KEY CLUSTERED (DeviceKey);
IF OBJECT_ID(N'dw.PK_DimCountry', N'PK') IS NULL
    ALTER TABLE dw.DimCountry ADD CONSTRAINT PK_DimCountry PRIMARY KEY CLUSTERED (CountryKey);
IF OBJECT_ID(N'dw.PK_DimChannel', N'PK') IS NULL
    ALTER TABLE dw.DimChannel ADD CONSTRAINT PK_DimChannel PRIMARY KEY CLUSTERED (ChannelKey);
IF OBJECT_ID(N'dw.PK_DimDemographics', N'PK') IS NULL
    ALTER TABLE dw.DimDemographics ADD CONSTRAINT PK_DimDemographics PRIMARY KEY CLUSTERED (DemographicsKey);
IF OBJECT_ID(N'dw.PK_FactPurchase', N'PK') IS NULL
    ALTER TABLE dw.FactPurchase ADD CONSTRAINT PK_FactPurchase PRIMARY KEY CLUSTERED (PurchaseKey);
GO
IF OBJECT_ID(N'dw.UQ_DimDate_FullDate', N'UQ') IS NULL
    ALTER TABLE dw.DimDate ADD CONSTRAINT UQ_DimDate_FullDate UNIQUE (FullDate);
IF OBJECT_ID(N'dw.UQ_DimTime_HourOfDay', N'UQ') IS NULL
    ALTER TABLE dw.DimTime ADD CONSTRAINT UQ_DimTime_HourOfDay UNIQUE (HourOfDay);
IF OBJECT_ID(N'dw.UQ_DimDevice_DeviceID', N'UQ') IS NULL
    ALTER TABLE dw.DimDevice ADD CONSTRAINT UQ_DimDevice_DeviceID UNIQUE (DeviceID);
IF OBJECT_ID(N'dw.UQ_DimCountry_CountryName', N'UQ') IS NULL
    ALTER TABLE dw.DimCountry ADD CONSTRAINT UQ_DimCountry_CountryName UNIQUE (CountryName);
IF OBJECT_ID(N'dw.UQ_DimChannel_Source_Browser', N'UQ') IS NULL
    ALTER TABLE dw.DimChannel ADD CONSTRAINT UQ_DimChannel_Source_Browser UNIQUE (Source, Browser);
IF OBJECT_ID(N'dw.UQ_DimDemographics_SexCode_Age', N'UQ') IS NULL
    ALTER TABLE dw.DimDemographics ADD CONSTRAINT UQ_DimDemographics_SexCode_Age UNIQUE (SexCode, Age);
IF OBJECT_ID(N'dw.UQ_FactPurchase_UserID', N'UQ') IS NULL
    ALTER TABLE dw.FactPurchase ADD CONSTRAINT UQ_FactPurchase_UserID UNIQUE (UserID);
GO
IF OBJECT_ID(N'dw.CK_DimDate_DayOfWeek', N'C') IS NULL
    ALTER TABLE dw.DimDate WITH CHECK ADD CONSTRAINT CK_DimDate_DayOfWeek CHECK (DayOfWeekNumber BETWEEN 0 AND 7);
IF OBJECT_ID(N'dw.CK_DimDate_Month', N'C') IS NULL
    ALTER TABLE dw.DimDate WITH CHECK ADD CONSTRAINT CK_DimDate_Month CHECK (MonthNumber BETWEEN 0 AND 12);
IF OBJECT_ID(N'dw.CK_DimDate_Quarter', N'C') IS NULL
    ALTER TABLE dw.DimDate WITH CHECK ADD CONSTRAINT CK_DimDate_Quarter CHECK (CalendarQuarter BETWEEN 0 AND 4);

IF OBJECT_ID(N'dw.CK_DimTime_HourOfDay', N'C') IS NULL
    ALTER TABLE dw.DimTime WITH CHECK ADD CONSTRAINT CK_DimTime_HourOfDay CHECK (HourOfDay BETWEEN 0 AND 23 OR HourOfDay = 99);

IF OBJECT_ID(N'dw.CK_DimDevice_AccountCount', N'C') IS NULL
    ALTER TABLE dw.DimDevice WITH CHECK ADD CONSTRAINT CK_DimDevice_AccountCount CHECK (AccountCount >= 0);
IF OBJECT_ID(N'dw.CK_DimDevice_SharedFlag', N'C') IS NULL
    ALTER TABLE dw.DimDevice WITH CHECK ADD CONSTRAINT CK_DimDevice_SharedFlag
        CHECK ((AccountCount > 1 AND IsSharedDevice = 1) OR (AccountCount <= 1 AND IsSharedDevice = 0));

IF OBJECT_ID(N'dw.CK_DimDemographics_Sex', N'C') IS NULL
    ALTER TABLE dw.DimDemographics WITH CHECK ADD CONSTRAINT CK_DimDemographics_Sex CHECK (SexCode IN ('M', 'F', 'U'));
IF OBJECT_ID(N'dw.CK_DimDemographics_Age', N'C') IS NULL
    ALTER TABLE dw.DimDemographics WITH CHECK ADD CONSTRAINT CK_DimDemographics_Age CHECK (Age BETWEEN 0 AND 120);

IF OBJECT_ID(N'dw.CK_FactPurchase_IsFraud', N'C') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT CK_FactPurchase_IsFraud CHECK (IsFraud IN (0, 1));
IF OBJECT_ID(N'dw.CK_FactPurchase_IsEarlyPurchase', N'C') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT CK_FactPurchase_IsEarlyPurchase CHECK (IsEarlyPurchase IN (0, 1));
IF OBJECT_ID(N'dw.CK_FactPurchase_Seconds', N'C') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT CK_FactPurchase_Seconds CHECK (SecondsToPurchase >= 0);
IF OBJECT_ID(N'dw.CK_FactPurchase_Value', N'C') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT CK_FactPurchase_Value CHECK (PurchaseValue >= 0);
IF OBJECT_ID(N'dw.CK_FactPurchase_EarlyRule', N'C') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT CK_FactPurchase_EarlyRule
        CHECK ((IsEarlyPurchase = 1 AND SecondsToPurchase <= 3600) OR (IsEarlyPurchase = 0 AND SecondsToPurchase > 3600));
GO

IF OBJECT_ID(N'dw.FK_FactPurchase_DimDate', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimDate
        FOREIGN KEY (DateKey) REFERENCES dw.DimDate (DateKey);
IF OBJECT_ID(N'dw.FK_FactPurchase_DimTime', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimTime
        FOREIGN KEY (TimeKey) REFERENCES dw.DimTime (TimeKey);
IF OBJECT_ID(N'dw.FK_FactPurchase_DimDevice', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimDevice
        FOREIGN KEY (DeviceKey) REFERENCES dw.DimDevice (DeviceKey);
IF OBJECT_ID(N'dw.FK_FactPurchase_DimCountry', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimCountry
        FOREIGN KEY (CountryKey) REFERENCES dw.DimCountry (CountryKey);
IF OBJECT_ID(N'dw.FK_FactPurchase_DimChannel', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimChannel
        FOREIGN KEY (ChannelKey) REFERENCES dw.DimChannel (ChannelKey);
IF OBJECT_ID(N'dw.FK_FactPurchase_DimDemographics', N'F') IS NULL
    ALTER TABLE dw.FactPurchase WITH CHECK ADD CONSTRAINT FK_FactPurchase_DimDemographics
        FOREIGN KEY (DemographicsKey) REFERENCES dw.DimDemographics (DemographicsKey);
GO
SELECT o.type_desc AS ConstraintType, COUNT(*) AS ConstraintCount
FROM sys.objects o
WHERE o.schema_id = SCHEMA_ID(N'dw') AND o.type IN ('PK', 'UQ', 'C', 'D', 'F')
GROUP BY o.type_desc ORDER BY o.type_desc;
GO
