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