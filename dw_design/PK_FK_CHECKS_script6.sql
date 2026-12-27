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