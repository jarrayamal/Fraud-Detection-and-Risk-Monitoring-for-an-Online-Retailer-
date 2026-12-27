/* =====================================================================
   PHASE 2 - STAGE 1 : DATA PROFILING QUERIES (SQL Server / SSMS)
   Project : Fraud Detection and Risk Monitoring for an Online Retailer
   Purpose : Reproduce, in SQL Server, every profiling number quoted in
             the Profiling Report. This script only READS and MEASURES.
             It does not clean anything (cleaning happens later in ETL).
   Files   : Fraud_Data.csv, IpAddress_to_Country.csv
   Expected results are written in comments as "EXPECTED:".
   NOTE    : Expected values were computed on the original files with
             Python; run this script and compare. Any difference = tell me.
   ===================================================================== */

/* ---------------------------------------------------------------------
   SECTION 0 - SCRATCH DATABASE AND RAW LANDING TABLES
   We land every column as TEXT first. Why? If a value is malformed, a typed
   table would reject the whole load and hide the problem. With text we can
   LOOK for problems using TRY_CAST (returns NULL instead of an error).
   --------------------------------------------------------------------- */
IF DB_ID(N'Fraud_Profiling') IS NULL
    CREATE DATABASE Fraud_Profiling;
GO
USE Fraud_Profiling;
GO

DROP TABLE IF EXISTS dbo.Fraud_Data_Raw;
CREATE TABLE dbo.Fraud_Data_Raw (
    user_id        VARCHAR(50),
    signup_time    VARCHAR(50),
    purchase_time  VARCHAR(50),
    purchase_value VARCHAR(50),
    device_id      VARCHAR(50),
    source         VARCHAR(50),
    browser        VARCHAR(50),
    sex            VARCHAR(50),
    age            VARCHAR(50),
    ip_address     VARCHAR(50),
    class          VARCHAR(50)
);

DROP TABLE IF EXISTS dbo.IpAddress_to_Country_Raw;
CREATE TABLE dbo.IpAddress_to_Country_Raw (
    lower_bound_ip_address VARCHAR(50),
    upper_bound_ip_address VARCHAR(50),
    country                VARCHAR(100)
);
GO

/* ---------------------------------------------------------------------
   LOAD THE CSV FILES  (CHANGE THE PATHS to where YOUR files are.)
   The path must be readable by the SQL Server service account (e.g.
   C:\Data\ ). Both files use LF line endings, hence ROWTERMINATOR 0x0a.
   Requires SQL Server 2017 or later (FORMAT = 'CSV').
   Alternative if BULK INSERT fails: SSMS > right-click database >
   Tasks > Import Flat File..., and set every column type to varchar.
   --------------------------------------------------------------------- */
TRUNCATE TABLE dbo.Fraud_Data_Raw;
BULK INSERT dbo.Fraud_Data_Raw
FROM 'C:\Data\Fraud_Data.csv'
WITH (FORMAT = 'CSV', FIELDQUOTE = '"', FIRSTROW = 2,
      FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

TRUNCATE TABLE dbo.IpAddress_to_Country_Raw;
BULK INSERT dbo.IpAddress_to_Country_Raw
FROM 'C:\Data\IpAddress_to_Country.csv'
WITH (FORMAT = 'CSV', FIELDQUOTE = '"', FIRSTROW = 2,
      FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

/* ---------------------------------------------------------------------
   SECTION 0b - TYPED VIEW / TABLE USED BY THE QUERIES BELOW
   TRY_CAST gives NULL when a value cannot be converted, so we can count
   conversion failures in Section 2.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vFraud AS
SELECT  TRY_CAST(user_id        AS INT)           AS user_id,
        TRY_CAST(signup_time    AS DATETIME2(0))  AS signup_time,
        TRY_CAST(purchase_time  AS DATETIME2(0))  AS purchase_time,
        TRY_CAST(purchase_value AS INT)           AS purchase_value,
        device_id, source, browser, sex,
        TRY_CAST(age            AS INT)           AS age,
        TRY_CAST(ip_address     AS FLOAT)         AS ip_address,
        TRY_CAST(class          AS INT)           AS is_fraud
FROM dbo.Fraud_Data_Raw;
GO

/* Range table: some lower bounds are written in scientific notation in the
   CSV (e.g. 1.024e+09), so we go TEXT -> FLOAT -> BIGINT.               */
DROP TABLE IF EXISTS dbo.IpRange;
SELECT  CAST(TRY_CAST(lower_bound_ip_address AS FLOAT) AS BIGINT) AS ip_lower,
        TRY_CAST(upper_bound_ip_address AS BIGINT)                AS ip_upper,
        country
INTO dbo.IpRange
FROM dbo.IpAddress_to_Country_Raw;
CREATE UNIQUE CLUSTERED INDEX IX_IpRange_Lower ON dbo.IpRange (ip_lower);
GO

/* =====================================================================
   SECTION 1 - SIZE OF EACH FILE
   ===================================================================== */
SELECT 'Fraud_Data' AS file_name, COUNT(*) AS row_count FROM dbo.Fraud_Data_Raw
UNION ALL
SELECT 'IpAddress_to_Country', COUNT(*) FROM dbo.IpAddress_to_Country_Raw;
-- EXPECTED: Fraud_Data = 151112 ; IpAddress_to_Country = 138846
-- Columns: Fraud_Data = 11 ; IpAddress_to_Country = 3

/* =====================================================================
   SECTION 2 - NULLS / EMPTY VALUES AND TYPE-CONVERSION FAILURES
   ===================================================================== */
-- 2a. NULL or empty text per column (purchase file)
SELECT
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(user_id)),'')        IS NULL THEN 1 ELSE 0 END) AS user_id_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(signup_time)),'')    IS NULL THEN 1 ELSE 0 END) AS signup_time_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(purchase_time)),'')  IS NULL THEN 1 ELSE 0 END) AS purchase_time_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(purchase_value)),'') IS NULL THEN 1 ELSE 0 END) AS purchase_value_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(device_id)),'')      IS NULL THEN 1 ELSE 0 END) AS device_id_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(source)),'')         IS NULL THEN 1 ELSE 0 END) AS source_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(browser)),'')        IS NULL THEN 1 ELSE 0 END) AS browser_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(sex)),'')            IS NULL THEN 1 ELSE 0 END) AS sex_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(age)),'')            IS NULL THEN 1 ELSE 0 END) AS age_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(ip_address)),'')     IS NULL THEN 1 ELSE 0 END) AS ip_address_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(class)),'')          IS NULL THEN 1 ELSE 0 END) AS class_nulls
FROM dbo.Fraud_Data_Raw;
-- EXPECTED: all 0

-- 2b. NULL or empty text per column (IP range file)
SELECT
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(lower_bound_ip_address)),'') IS NULL THEN 1 ELSE 0 END) AS lower_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(upper_bound_ip_address)),'') IS NULL THEN 1 ELSE 0 END) AS upper_nulls,
  SUM(CASE WHEN NULLIF(LTRIM(RTRIM(country)),'')                IS NULL THEN 1 ELSE 0 END) AS country_nulls
FROM dbo.IpAddress_to_Country_Raw;
-- EXPECTED: all 0

-- 2c. Values that FAIL conversion to the intended type (non-null text, NULL after TRY_CAST)
SELECT
  SUM(CASE WHEN user_id        IS NOT NULL AND TRY_CAST(user_id AS INT)               IS NULL THEN 1 ELSE 0 END) AS bad_user_id,
  SUM(CASE WHEN signup_time    IS NOT NULL AND TRY_CAST(signup_time AS DATETIME2(0))  IS NULL THEN 1 ELSE 0 END) AS bad_signup_time,
  SUM(CASE WHEN purchase_time  IS NOT NULL AND TRY_CAST(purchase_time AS DATETIME2(0)) IS NULL THEN 1 ELSE 0 END) AS bad_purchase_time,
  SUM(CASE WHEN purchase_value IS NOT NULL AND TRY_CAST(purchase_value AS INT)        IS NULL THEN 1 ELSE 0 END) AS bad_purchase_value,
  SUM(CASE WHEN age            IS NOT NULL AND TRY_CAST(age AS INT)                   IS NULL THEN 1 ELSE 0 END) AS bad_age,
  SUM(CASE WHEN ip_address     IS NOT NULL AND TRY_CAST(ip_address AS FLOAT)          IS NULL THEN 1 ELSE 0 END) AS bad_ip,
  SUM(CASE WHEN class          IS NOT NULL AND TRY_CAST(class AS INT)                 IS NULL THEN 1 ELSE 0 END) AS bad_class
FROM dbo.Fraud_Data_Raw;
-- EXPECTED: all 0

-- 2d. Range file: bounds that fail conversion
SELECT COUNT(*) AS bad_range_rows
FROM dbo.IpRange WHERE ip_lower IS NULL OR ip_upper IS NULL;
-- EXPECTED: 0

/* =====================================================================
   SECTION 3 - DUPLICATES
   ===================================================================== */
-- 3a. Fully identical rows
SELECT COUNT(*) AS fully_duplicated_rows FROM (
    SELECT user_id, signup_time, purchase_time, purchase_value, device_id,
           source, browser, sex, age, ip_address, class,
           COUNT(*) AS n
    FROM dbo.Fraud_Data_Raw
    GROUP BY user_id, signup_time, purchase_time, purchase_value, device_id,
             source, browser, sex, age, ip_address, class
    HAVING COUNT(*) > 1) d;
-- EXPECTED: 0

-- 3b. Duplicate business key (user_id)
SELECT COUNT(*) AS user_ids_appearing_more_than_once FROM (
    SELECT user_id FROM dbo.Fraud_Data_Raw GROUP BY user_id HAVING COUNT(*) > 1) d;
-- EXPECTED: 0  (so: one row per customer, 151112 distinct user_id)

SELECT COUNT(DISTINCT user_id) AS distinct_users, MIN(user_id) AS min_user_id, MAX(user_id) AS max_user_id
FROM dbo.vFraud;
-- EXPECTED: 151112 ; 2 ; 400000

/* =====================================================================
   SECTION 4 - CARDINALITY AND CATEGORIES
   ===================================================================== */
SELECT COUNT(DISTINCT device_id) AS distinct_devices,
       COUNT(DISTINCT source)    AS distinct_sources,
       COUNT(DISTINCT browser)   AS distinct_browsers,
       COUNT(DISTINCT sex)       AS distinct_sex,
       COUNT(DISTINCT is_fraud)  AS distinct_class,
       COUNT(DISTINCT ip_address) AS distinct_ip
FROM dbo.vFraud;
-- EXPECTED: 137956 ; 3 ; 5 ; 2 ; 2 ; 143512

SELECT 'source' AS col, source AS value, COUNT(*) AS n FROM dbo.vFraud GROUP BY source
UNION ALL SELECT 'browser', browser, COUNT(*) FROM dbo.vFraud GROUP BY browser
UNION ALL SELECT 'sex',     sex,     COUNT(*) FROM dbo.vFraud GROUP BY sex
UNION ALL SELECT 'class',   CAST(is_fraud AS VARCHAR(5)), COUNT(*) FROM dbo.vFraud GROUP BY is_fraud
ORDER BY col, n DESC;
-- EXPECTED: SEO 60615 / Ads 59881 / Direct 30616 ; Chrome 61432 / IE 36727 /
--           Safari 24667 / FireFox 24610 / Opera 3676 ; M 88293 / F 62819 ;
--           class 0 = 136961 / class 1 = 14151

-- Spaces or case problems in the categories
SELECT SUM(CASE WHEN source  <> LTRIM(RTRIM(source))  THEN 1 ELSE 0 END) AS source_spaces,
       SUM(CASE WHEN browser <> LTRIM(RTRIM(browser)) THEN 1 ELSE 0 END) AS browser_spaces,
       SUM(CASE WHEN sex     <> LTRIM(RTRIM(sex))     THEN 1 ELSE 0 END) AS sex_spaces,
       SUM(CASE WHEN device_id COLLATE Latin1_General_BIN <> UPPER(device_id) COLLATE Latin1_General_BIN THEN 1 ELSE 0 END) AS device_not_upper,
       SUM(CASE WHEN LEN(device_id) <> 13 THEN 1 ELSE 0 END) AS device_len_not_13
FROM dbo.vFraud;
-- EXPECTED: all 0

/* =====================================================================
   SECTION 5 - DATES AND TIMES
   ===================================================================== */
SELECT MIN(signup_time) AS first_signup, MAX(signup_time) AS last_signup,
       MIN(purchase_time) AS first_purchase, MAX(purchase_time) AS last_purchase,
       COUNT(DISTINCT CAST(purchase_time AS DATE)) AS distinct_purchase_days,
       COUNT(DISTINCT CAST(signup_time   AS DATE)) AS distinct_signup_days
FROM dbo.vFraud;
-- EXPECTED: 2015-01-01 00:00:42 ; 2015-08-18 04:40:29 ; 2015-01-01 00:00:44 ;
--           2015-12-16 02:56:05 ; 350 ; 230

-- Purchase before sign-up (logical error)?
SELECT COUNT(*) AS purchase_before_signup FROM dbo.vFraud WHERE purchase_time < signup_time;
-- EXPECTED: 0

-- Delay between sign-up and purchase
SELECT MIN(DATEDIFF(SECOND, signup_time, purchase_time)) AS min_seconds,
       MAX(DATEDIFF(SECOND, signup_time, purchase_time)) / 3600.0 AS max_hours,
       AVG(CASE WHEN is_fraud = 0 THEN DATEDIFF(SECOND, signup_time, purchase_time) / 3600.0 END) AS avg_hours_legit,
       AVG(CASE WHEN is_fraud = 1 THEN DATEDIFF(SECOND, signup_time, purchase_time) / 3600.0 END) AS avg_hours_fraud
FROM dbo.vFraud;
-- EXPECTED: 1 ; about 2880.0 (about 120 days) ; about 1442 ; about 673

-- The "1 second" cluster and the 1-hour early purchases (Q6)
SELECT
  SUM(CASE WHEN DATEDIFF(SECOND, signup_time, purchase_time) = 1 THEN 1 ELSE 0 END)                       AS purchases_exactly_1s,
  SUM(CASE WHEN DATEDIFF(SECOND, signup_time, purchase_time) = 1 AND is_fraud = 1 THEN 1 ELSE 0 END)      AS of_which_fraud,
  SUM(CASE WHEN DATEDIFF(SECOND, signup_time, purchase_time) <= 3600 THEN 1 ELSE 0 END)                  AS purchases_within_1h,
  SUM(CASE WHEN DATEDIFF(SECOND, signup_time, purchase_time) <= 3600 AND is_fraud = 1 THEN 1 ELSE 0 END)  AS fraud_within_1h
FROM dbo.vFraud;
-- EXPECTED: 7600 ; 7600 ; 7641 ; 7604   (7641/151112 = 5.06% ; 7604/7641 = 99.5%)

-- Purchases per month (incomplete end of data)
SELECT MONTH(purchase_time) AS m, COUNT(*) AS purchases
FROM dbo.vFraud GROUP BY MONTH(purchase_time) ORDER BY m;
-- EXPECTED: 1:10097 2:6449 3:12090 4:16551 5:19364 6:18908 7:19507 8:18662 9:14347 10:9815 11:4743 12:579

-- Purchases on the last days (partial data)
SELECT TOP 3 CAST(purchase_time AS DATE) AS d, COUNT(*) AS purchases
FROM dbo.vFraud GROUP BY CAST(purchase_time AS DATE) ORDER BY d DESC;
-- EXPECTED: 2015-12-16 : 1 ; 2015-12-15 : 3 ; 2015-12-14 : 7

/* =====================================================================
   SECTION 6 - NUMERIC COLUMNS AND OUTLIERS
   ===================================================================== */
SELECT MIN(purchase_value) AS pv_min, MAX(purchase_value) AS pv_max,
       AVG(CAST(purchase_value AS FLOAT)) AS pv_avg,
       MIN(age) AS age_min, MAX(age) AS age_max
FROM dbo.vFraud;
-- EXPECTED: 9 ; 154 ; about 36.94 ; 18 ; 76

-- Quartiles and IQR fence (1.5 x IQR rule)
;WITH q AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY purchase_value) OVER () AS q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY purchase_value) OVER () AS q3
    FROM dbo.vFraud)
SELECT q.q1, q.q3, q.q3 + 1.5 * (q.q3 - q.q1) AS upper_fence,
       (SELECT COUNT(*) FROM dbo.vFraud v
         WHERE v.purchase_value > q.q3 + 1.5 * (q.q3 - q.q1)) AS rows_above_fence
FROM q;
-- EXPECTED: 22 ; 49 ; 89.5 ; 1067

;WITH q AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY age) OVER () AS q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY age) OVER () AS q3
    FROM dbo.vFraud)
SELECT q.q1, q.q3, q.q3 + 1.5 * (q.q3 - q.q1) AS upper_fence,
       (SELECT COUNT(*) FROM dbo.vFraud v WHERE v.age > q.q3 + 1.5 * (q.q3 - q.q1)) AS rows_above_fence
FROM q;
-- EXPECTED: 27 ; 39 ; 57 ; 776

-- Purchase value: fraud vs legitimate (Q9)
SELECT is_fraud, COUNT(*) AS n, AVG(CAST(purchase_value AS FLOAT)) AS avg_value
FROM dbo.vFraud GROUP BY is_fraud;
-- EXPECTED: 0 -> about 36.93 ; 1 -> about 36.99  (almost no difference)

/* =====================================================================
   SECTION 7 - DEVICES (Q10, KPI 9)
   ===================================================================== */
;WITH dev AS (
    SELECT device_id, COUNT(DISTINCT user_id) AS users_on_device
    FROM dbo.vFraud GROUP BY device_id)
SELECT COUNT(*) AS total_devices,
       SUM(CASE WHEN users_on_device > 1 THEN 1 ELSE 0 END) AS shared_devices,
       100.0 * SUM(CASE WHEN users_on_device > 1 THEN 1 ELSE 0 END) / COUNT(*) AS pct_shared,
       MAX(users_on_device) AS max_users_one_device
FROM dev;
-- EXPECTED: 137956 ; 6175 ; about 4.48 ; 20

;WITH dev AS (
    SELECT device_id, COUNT(DISTINCT user_id) AS users_on_device
    FROM dbo.vFraud GROUP BY device_id)
SELECT CASE WHEN d.users_on_device > 1 THEN 'shared device' ELSE 'single-user device' END AS device_type,
       COUNT(*) AS purchases,
       100.0 * AVG(CAST(v.is_fraud AS FLOAT)) AS fraud_rate_pct
FROM dbo.vFraud v JOIN dev d ON d.device_id = v.device_id
GROUP BY CASE WHEN d.users_on_device > 1 THEN 'shared device' ELSE 'single-user device' END;
-- EXPECTED: shared 19331 purchases, about 52.46% ; single-user 131781, about 3.04%

/* =====================================================================
   SECTION 8 - IP ADDRESS COLUMN
   ===================================================================== */
SELECT SUM(CASE WHEN ip_address <> FLOOR(ip_address) THEN 1 ELSE 0 END) AS ip_with_decimals,
       MIN(ip_address) AS min_ip, MAX(ip_address) AS max_ip
FROM dbo.vFraud;
-- EXPECTED: 151111 ; about 52093.5 ; about 4294850499.68

-- IP addresses used by more than one purchase
;WITH ipc AS (SELECT ip_address, COUNT(*) AS n FROM dbo.vFraud GROUP BY ip_address HAVING COUNT(*) > 1)
SELECT COUNT(*) AS repeated_ips, SUM(n) AS purchases_on_repeated_ips FROM ipc;
-- EXPECTED: 760 repeated IP values covering 8360 purchases (fraud rate about 91.3%)

/* =====================================================================
   SECTION 9 - IP RANGE FILE QUALITY
   ===================================================================== */
SELECT COUNT(*) AS ranges, COUNT(DISTINCT country) AS countries,
       MIN(ip_lower) AS min_lower, MAX(ip_upper) AS max_upper,
       SUM(CASE WHEN ip_lower > ip_upper THEN 1 ELSE 0 END) AS inverted_ranges
FROM dbo.IpRange;
-- EXPECTED: 138846 ; 235 ; 16777216 ; 3758096383 ; 0

-- Lower bounds written in scientific notation in the CSV
SELECT COUNT(*) AS lower_in_scientific_notation
FROM dbo.IpAddress_to_Country_Raw WHERE lower_bound_ip_address LIKE '%e+%';
-- EXPECTED: 12

-- Overlapping ranges and gaps (compare each range to the previous one)
;WITH r AS (
    SELECT ip_lower, ip_upper,
           LAG(ip_upper) OVER (ORDER BY ip_lower) AS prev_upper
    FROM dbo.IpRange)
SELECT SUM(CASE WHEN ip_lower <= prev_upper     THEN 1 ELSE 0 END) AS overlaps,
       SUM(CASE WHEN ip_lower >  prev_upper + 1 THEN 1 ELSE 0 END) AS gaps
FROM r;
-- EXPECTED: 0 ; 3370

-- Irregular country names
SELECT country, COUNT(*) AS ranges
FROM dbo.IpRange
WHERE country LIKE '%;%' OR country LIKE '%(%'
GROUP BY country ORDER BY country;
-- EXPECTED: 8 names: Bonaire; Sint Eustatius; Saba | Croatia (LOCAL Name: Hrvatska) |
--           Holy See (VATICAN City State) | Iran (ISLAMIC Republic Of) |
--           Slovakia (SLOVAK Republic) | Taiwan; Republic of China (ROC) |
--           Virgin Islands (BRITISH) | Virgin Islands (U.S.)   (1413 ranges in total)

/* =====================================================================
   SECTION 10 - RELATIONSHIP TEST: PURCHASE FILE -> IP RANGE FILE
   OUTER APPLY + TOP 1 finds, for each purchase, the last range that starts
   at or before the IP, then we check the IP is not past that range's end.
   This is fast because it uses the index on ip_lower (a BETWEEN join
   would scan far more rows).
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS dbo.PurchaseCountry;
SELECT v.user_id, v.is_fraud, v.ip_address,
       CAST(FLOOR(v.ip_address) AS BIGINT) AS ip_int,
       m.country
INTO dbo.PurchaseCountry
FROM dbo.vFraud v
OUTER APPLY (
    SELECT TOP (1) r.country, r.ip_upper
    FROM dbo.IpRange r
    WHERE r.ip_lower <= CAST(FLOOR(v.ip_address) AS BIGINT)
    ORDER BY r.ip_lower DESC) x
OUTER APPLY (SELECT CASE WHEN CAST(FLOOR(v.ip_address) AS BIGINT) <= x.ip_upper
                         THEN x.country END AS country) m;

SELECT COUNT(*) AS purchases,
       SUM(CASE WHEN country IS NOT NULL THEN 1 ELSE 0 END) AS matched,
       SUM(CASE WHEN country IS NULL     THEN 1 ELSE 0 END) AS unmatched,
       COUNT(DISTINCT country) AS countries_found
FROM dbo.PurchaseCountry;
-- EXPECTED: 151112 ; 129146 ; 21966 ; 181

-- Why are they unmatched?
SELECT CASE WHEN ip_int > (SELECT MAX(ip_upper) FROM dbo.IpRange) THEN 'above last range (224.0.0.0 and up)'
            WHEN ip_int < (SELECT MIN(ip_lower) FROM dbo.IpRange) THEN 'below first range (before 1.0.0.0)'
            ELSE 'inside a gap of the range file' END AS reason,
       COUNT(*) AS purchases, 100.0 * AVG(CAST(is_fraud AS FLOAT)) AS fraud_rate_pct
FROM dbo.PurchaseCountry WHERE country IS NULL
GROUP BY CASE WHEN ip_int > (SELECT MAX(ip_upper) FROM dbo.IpRange) THEN 'above last range (224.0.0.0 and up)'
              WHEN ip_int < (SELECT MIN(ip_lower) FROM dbo.IpRange) THEN 'below first range (before 1.0.0.0)'
              ELSE 'inside a gap of the range file' END;
-- EXPECTED: above 19383 ; below 634 ; gap 1949  (fraud rate of all unmatched about 8.57%)

/* =====================================================================
   SECTION 11 - BUSINESS SANITY CHECKS (Phase 1 KPIs on the raw data)
   ===================================================================== */
SELECT COUNT(*) AS purchases,
       SUM(is_fraud) AS fraud_purchases,
       100.0 * SUM(is_fraud) / COUNT(*) AS fraud_rate_pct,
       100.0 * SUM(CASE WHEN is_fraud = 1 THEN purchase_value END) / SUM(purchase_value) AS fraud_value_rate_pct
FROM dbo.vFraud;
-- EXPECTED: 151112 ; 14151 ; about 9.36 ; about 9.38

-- Countries above twice the overall fraud rate (KPI 7)
;WITH c AS (
    SELECT country, COUNT(*) AS n, 1.0 * SUM(is_fraud) / COUNT(*) AS rate
    FROM dbo.PurchaseCountry WHERE country IS NOT NULL GROUP BY country),
o AS (SELECT 1.0 * SUM(is_fraud) / COUNT(*) AS overall FROM dbo.PurchaseCountry)
SELECT SUM(CASE WHEN c.rate > 2 * o.overall THEN 1 ELSE 0 END) AS countries_above_2x,
       SUM(CASE WHEN c.rate > 2 * o.overall AND c.n >= 100 THEN 1 ELSE 0 END) AS of_which_100_plus_purchases
FROM c CROSS JOIN o;
-- EXPECTED: 15 ; 6   (many countries have very few purchases: 94 of 181 have fewer than 30)
-- END OF PROFILING SCRIPT
