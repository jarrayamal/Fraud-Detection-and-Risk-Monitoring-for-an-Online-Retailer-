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
