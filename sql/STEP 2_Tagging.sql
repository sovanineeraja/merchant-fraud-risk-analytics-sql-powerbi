
-- Drop the helper table if it already exists
IF OBJECT_ID('dbo.Fraud_Windows', 'U') IS NOT NULL   -- 'U' = user table
    DROP TABLE dbo.Fraud_Windows;
GO

-- Build per-account fraud time windows
--  For each accountID that appears in Fraud_Transactions (i.e., known fraud),
--   compute:
--      - FraudStart = earliest fraud transaction datetime
--      - FraudEnd   = latest  fraud transaction datetime
--
-- Later this will be used to tag every transaction as:
--   - 0 = non-fraud           (account never appears here)
--   - 1 = fraud               (txn datetime between FraudStart and FraudEnd)
--   - 2 = pre-fraud/unknown   (same account but outside that window)

 -- FraudStart:
    --   - Building a full datetime from transactionDate + transactionTime
    --   - TRY_CONVERT so bad values become NULL instead of crashing
    --   - MIN(...) gives the earliest (first) fraud time for this account, MAX(...) gives the latest fraud time
    --for this account (end of the fraud period)

    -- Store results into a physical table Fraud_Windows with columns:
--   - accountID   (from f.accountID)
--   - FraudStart  (datetime)
--   - FraudEnd    (datetime)
--
-- Only accounts that have at least one row in Fraud_Transactions will appear.
-------------------------------------------------------------------------------
SELECT
    f.accountID,
    MIN(
        TRY_CONVERT(
            datetime,
            CONCAT(
                f.transactionDate,                
                ' ',                             
                dbo.fn_FormatTime6(f.transactionTime)  -- 'hhmmss' cleaned to 6 digits using the function previously created
            )
        )
    ) AS FraudStart,
    MAX(
        TRY_CONVERT(
            datetime,
            CONCAT(
                f.transactionDate,
                ' ',
                dbo.fn_FormatTime6(f.transactionTime)
            )
        )
    ) AS FraudEnd
INTO dbo.Fraud_Windows
FROM dbo.Fraud_Transactions f
GROUP BY f.accountID;  -- one output row per accountID
GO


-- Tagged table

IF OBJECT_ID('dbo.Tagged', 'U') IS NOT NULL  
    DROP TABLE dbo.Tagged;
GO

--  Create the Tagged table
-- For each transaction, we:
--   - compute a clean datetime (txn_datetime)
--   - assign a fraud label: 0 = non-fraud, 1 = fraud, 2 = pre-fraud/unknown
--------------------------------------------------------------------------------
SELECT t.*,
    --    Result: txn_datetime is a proper datetime column we can compare
    --    against FraudStart and FraudEnd.
    -------------------------------------------------------------------------
    TRY_CONVERT(
        datetime,
        CONCAT(
            t.transactionDate,                  -- date part (string)
            ' ',                                -- space separator between date and time
            dbo.fn_FormatTime6(t.transactionTime)  -- normalized 6-digit time
        )
    ) AS txn_datetime,

    -------------------------------------------------------------------------
    -- Fraud label:
    --      - If accountID is NOT in fraud data at all:
    --            Fraud_Label = 0 (non-fraud)
    --
    --      - If accountID IS in fraud data, and this transaction's datetime
    --        falls within the fraud time period (FraudStart to FraudEnd):
    --            Fraud_Label = 1 (fraud)
    --
    --      - If accountID IS in fraud data, but this transaction's datetime
    --        is outside that fraud time period:
    --            Fraud_Label = 2 (pre-fraud / unknown)
    -------------------------------------------------------------------------
    CASE
        WHEN fw.accountID IS NULL THEN 0   -- account never appears in fraud → non-fraud
        WHEN TRY_CONVERT(
                datetime,
                CONCAT(
                    t.transactionDate,
                    ' ',
                    dbo.fn_FormatTime6(t.transactionTime)
                )
             )
             BETWEEN fw.FraudStart AND fw.FraudEnd
             THEN 1  -- within fraud window → fraud
        ELSE 2   -- same account but outside window → pre-fraud / unknown
    END AS Fraud_Label

-------------------------------------------------------------------------------
-- create the Tagged table with all selected columns:
--   - all t.* columns
--   - txn_datetime
--   - Fraud_Label
-------------------------------------------------------------------------------
INTO dbo.Tagged
FROM dbo.Untagged_Transactions_Acct t
LEFT JOIN dbo.Fraud_Windows fw
    ON t.accountID = fw.accountID;
GO
