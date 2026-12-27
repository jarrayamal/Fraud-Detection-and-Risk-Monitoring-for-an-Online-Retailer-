USE Fraud_Profiling;
GO

-- 1. Check imported records
SELECT
    (SELECT COUNT(*) FROM dbo.Fraud_Data_Raw) AS PurchaseRows,
    (SELECT COUNT(*) FROM dbo.IpAddress_to_Country_Raw) AS IPRanges;

-- 2. Check fraud distribution
SELECT
    COUNT(*) AS TotalPurchases,
    SUM(is_fraud) AS FraudPurchases,
    COUNT(*) - SUM(is_fraud) AS LegitimatePurchases,
    ROUND(100.0 * SUM(is_fraud) / COUNT(*), 2) AS FraudRate
FROM dbo.vFraud;

-- 3. Check country matching
SELECT
    COUNT(*) AS TotalPurchases,
    SUM(CASE WHEN country IS NOT NULL THEN 1 ELSE 0 END) AS Matched,
    SUM(CASE WHEN country IS NULL THEN 1 ELSE 0 END) AS Unmatched
FROM dbo.PurchaseCountry;