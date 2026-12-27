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