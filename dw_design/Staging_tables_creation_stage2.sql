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