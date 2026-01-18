USE MerchantFraudDB;
GO

-- Drop if it exists
IF OBJECT_ID('dbo.Account_Summary','U') IS NOT NULL
    DROP TABLE dbo.Account_Summary;
GO

WITH TxnWithDate AS (
  SELECT
    t.accountID,
    t.txn_datetime,
    t.transactionDate,
    t.transactionAmountUSD,
    t.Fraud_Label,
    t.accountCountry, t.accountState, t.accountCity,
    t.isUserRegistered, t.accountAge, t.accountOpenDate,
    t.numPaymentRejects1dPerUser,
    t.paymentInstrumentID, t.paymentInstrumentType
  FROM dbo.Tagged_Processed AS t
),
MaxDate AS (
  SELECT MAX(txn_datetime) AS max_txn_datetime FROM TxnWithDate
),
PerAccount AS (
  SELECT
    t.accountID,

    -- A. profile
    MIN(t.accountCountry)       AS accountCountry,
    MIN(t.accountState)         AS accountState,
    MIN(t.accountCity)          AS accountCity,
    MIN(t.isUserRegistered)     AS isUserRegistered,
    MAX(t.accountAge)           AS accountAge,
    MIN(t.accountOpenDate)      AS accountOpenDate,

    -- B. volume & spend
    COUNT(*)                                   AS txn_count,
    SUM(t.transactionAmountUSD)                AS total_amount_usd,
    AVG(1.0 * t.transactionAmountUSD)          AS avg_amount_usd,
    MAX(t.transactionAmountUSD)                AS max_amount_usd,

    -- C. fraud metrics
    SUM(CASE WHEN t.Fraud_Label = 1 THEN 1 ELSE 0 END)                  AS fraud_txn_count,
    SUM(CASE WHEN t.Fraud_Label = 1 THEN t.transactionAmountUSD ELSE 0 END) AS fraud_amount_usd,
    SUM(CASE WHEN t.Fraud_Label = 2 THEN 1 ELSE 0 END)                  AS pre_fraud_txn_count,
    SUM(CASE WHEN t.Fraud_Label = 2 THEN t.transactionAmountUSD ELSE 0 END) AS pre_fraud_amount_usd,

    -- D. recency
    MIN(t.txn_datetime) AS first_txn_datetime,
    MAX(t.txn_datetime) AS last_txn_datetime,
    MIN(t.transactionDate) AS first_txn_date,
    MAX(t.transactionDate) AS last_txn_date,

    -- E. velocity windows (relative to dataset as-of)
    SUM(CASE WHEN DATEDIFF(day, t.txn_datetime, md.max_txn_datetime) BETWEEN 0 AND 6  THEN 1 ELSE 0 END) AS txn_count_7d,
    SUM(CASE WHEN DATEDIFF(day, t.txn_datetime, md.max_txn_datetime) BETWEEN 0 AND 6  THEN t.transactionAmountUSD ELSE 0 END) AS amount_7d_usd,
    SUM(CASE WHEN DATEDIFF(day, t.txn_datetime, md.max_txn_datetime) BETWEEN 0 AND 29 THEN 1 ELSE 0 END) AS txn_count_30d,
    SUM(CASE WHEN DATEDIFF(day, t.txn_datetime, md.max_txn_datetime) BETWEEN 0 AND 29 THEN t.transactionAmountUSD ELSE 0 END) AS amount_30d_usd,
    SUM(CASE WHEN t.Fraud_Label = 1
              AND DATEDIFF(day, t.txn_datetime, md.max_txn_datetime) BETWEEN 0 AND 29
        THEN 1 ELSE 0 END) AS fraud_txn_count_30d,

    -- F. payment behaviour
    COUNT(DISTINCT t.paymentInstrumentID) AS distinct_payment_instruments,
    COUNT(DISTINCT NULLIF(UPPER(LTRIM(RTRIM(t.paymentInstrumentType))), '')) AS distinct_payment_types,
    MAX(CASE WHEN UPPER(LTRIM(RTRIM(t.paymentInstrumentType))) = 'C' THEN 1 ELSE 0 END) AS uses_credit_card,
    MAX(CASE WHEN UPPER(LTRIM(RTRIM(t.paymentInstrumentType))) = 'P' THEN 1 ELSE 0 END) AS uses_paypal,

    -- carry as-of
    MAX(md.max_txn_datetime) AS max_txn_datetime
  FROM TxnWithDate AS t
  CROSS JOIN MaxDate AS md
  GROUP BY t.accountID
)

SELECT
  pa.accountID,

  -- A
  pa.accountCountry, pa.accountState, pa.accountCity, pa.isUserRegistered,
  pa.accountAge, pa.accountOpenDate,

  -- B
  pa.txn_count, pa.total_amount_usd, pa.avg_amount_usd, pa.max_amount_usd,

  -- C
  pa.fraud_txn_count, pa.fraud_amount_usd,
  pa.pre_fraud_txn_count, pa.pre_fraud_amount_usd,
  CASE WHEN pa.txn_count = 0 THEN 0.0 ELSE 1.0 * pa.fraud_txn_count / pa.txn_count END AS fraud_rate,
  CASE WHEN pa.txn_count = 0 THEN 0.0 ELSE 1.0 * pa.pre_fraud_txn_count / pa.txn_count END AS pre_fraud_rate,
  CASE WHEN pa.fraud_txn_count > 0 THEN 1 ELSE 0 END AS has_any_fraud,

  -- D
  pa.first_txn_date, pa.last_txn_date,
  CASE
    WHEN pa.first_txn_datetime IS NULL OR pa.last_txn_datetime IS NULL
    THEN NULL
    ELSE DATEDIFF(day, pa.first_txn_datetime, pa.last_txn_datetime) + 1
  END AS account_lifetime_days,
  CASE
    WHEN pa.first_txn_datetime IS NULL OR pa.last_txn_datetime IS NULL
         OR DATEDIFF(day, pa.first_txn_datetime, pa.last_txn_datetime) + 1 <= 0
    THEN NULL
    ELSE 1.0 * pa.txn_count / (DATEDIFF(day, pa.first_txn_datetime, pa.last_txn_datetime) + 1)
  END AS avg_txn_per_day,
  CASE
    WHEN pa.last_txn_datetime IS NULL THEN NULL
    ELSE DATEDIFF(day, pa.last_txn_datetime, pa.max_txn_datetime)
  END AS days_since_last_txn,

  -- E
  pa.txn_count_7d, pa.amount_7d_usd,
  pa.txn_count_30d, pa.amount_30d_usd,
  pa.fraud_txn_count_30d,
  CASE WHEN pa.txn_count_30d = 0 THEN 0.0 ELSE 1.0 * pa.fraud_txn_count_30d / pa.txn_count_30d END AS fraud_rate_30d,

  -- F
  pa.distinct_payment_instruments,
  pa.distinct_payment_types,
  pa.uses_credit_card,
  pa.uses_paypal

INTO dbo.Account_Summary
FROM PerAccount AS pa;
GO

-- 1) Does the view expose the columns you need?
SELECT TOP 0 txn_datetime, transactionAmountUSD, Fraud_Label, accountCountry
FROM dbo.Tagged_Processed;

-- 2) Did preprocessing actually filter bad rows?
SELECT
  (SELECT COUNT(*) FROM dbo.Tagged)              AS rows_Tagged,
  (SELECT COUNT(*) FROM dbo.Tagged_Processed)    AS rows_Processed;

-- 3) Sanity on amounts after filter (should be zero rows)
SELECT COUNT(*) AS non_positive_usd
FROM dbo.Tagged_Processed
WHERE transactionAmountUSD <= 0;

-- 4) Label distribution (ensure all present as expected)
SELECT Fraud_Label, COUNT(*) FROM dbo.Tagged_Processed GROUP BY Fraud_Label;
