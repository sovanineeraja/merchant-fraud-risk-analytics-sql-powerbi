
-- Preprocessing
-- This view is the "clean, analysis-ready" version of Tagged.
-- Design logic:
--   1) Keep raw Tagged as it is (landing / raw layer).
--   2) In this view:
--        - DROP rows where critical fields are bad (datetime, amounts).
--        - REPLACE NULL with 0 only for certain numeric helper fields.
--        - KEEP NULLs for most categorical/text fields (they may be informative).
--   3) Expose Fraud_Label clearly for analysis / Power BI.

IF OBJECT_ID('dbo.Tagged_Processed', 'V') IS NOT NULL
    DROP VIEW dbo.Tagged_Processed;
GO

CREATE VIEW dbo.Tagged_Processed
AS
SELECT
    ------------------------------------------------------------------
    -- 1. Core identifiers (always keep as-is)
    -- These identify each row and account; NULL handling is not changed.
    ------------------------------------------------------------------
    t.transactionID,
    t.accountID,

    ------------------------------------------------------------------
    -- 2. Transaction amounts
    --
    -- Logic:
    --   - We REQUIRE amounts to be non-NULL and > 0 in the WHERE clause
    --     (so effectively, in this view, they will never be NULL or ? 0).
    --   - COALESCE here is defensive; given the WHERE, it should always
    --     return the actual amount. If you prefer, you could remove COALESCE.
    --
    -- Reason for filtering (in WHERE, below) instead of COALESCE-only:
    --   - For this fraud analysis, rows with NULL/zero/negative amounts
    --     are not meaningful purchases and can distort metrics.
    ------------------------------------------------------------------
    COALESCE(t.transactionAmountUSD, 0.0) AS transactionAmountUSD,
    COALESCE(t.transactionAmount,     0.0) AS transactionAmount,

    ------------------------------------------------------------------
    -- 3. Date/time fields
    --
    -- transactionDate, transactionTime:
    --   - Original string fields from the CSV, useful for debugging or
    --     if you want to see the raw format.
    --
    -- txn_datetime:
    --   - Parsed datetime created earlier (TRY_CONVERT).
    --   - We REQUIRE txn_datetime IS NOT NULL in the WHERE clause.
    --     If parsing failed => row is excluded from this view.
    --
    -- Reason: time-based analysis is central in fraud, so we drop rows
    -- with invalid datetime from the "clean" dataset (but they still exist
    -- in the raw Tagged table if you need to inspect them).
    ------------------------------------------------------------------
    t.transactionDate,
    t.transactionTime,
    t.txn_datetime,

    ------------------------------------------------------------------
    -- 4. Numeric helper fields where NULL is treated as 0
    --
    -- Logic:
    --   - These are counts / numeric features, not identifiers.
    --   - For exploration and BI visuals, a missing count is reasonably
    --     treated as 0 instead of leaving NULLs all over charts.
    --   - This is a design choice; if you want to distinguish "missing"
    --     from real zero, you could keep them as NULL instead.
    ------------------------------------------------------------------
    COALESCE(t.digitalItemCount,  0) AS digitalItemCount,
    COALESCE(t.physicalItemCount, 0) AS physicalItemCount,
    COALESCE(t.localHour,         0) AS localHour,

    ------------------------------------------------------------------
    -- 5. Categorical / text fields
    --
    -- Logic:
    --   - We KEEP NULLs here (no COALESCE), because "missing" or "unknown"
    --     itself may be informative (e.g., browserType = NULL might have
    --     a different fraud rate).
    --   - In analysis/Power BI, you can always group NULLs as a separate
    --     category if you want.
    ------------------------------------------------------------------
    t.transactionCurrencyCode,
    t.responseCode,
    t.purchaseProductType,
    t.shippingAddress,
    t.shippingPostalCode,
    t.shippingCity,
    t.shippingState,
    t.shippingCountry,
    t.cvvVerifyResult,
    t.paymentInstrumentID,
    t.paymentBillingAddress,
    t.paymentBillingPostalCode,
    t.paymentBillingState,
    t.paymentBillingCountryCode,
    t.paymentBillingName,
    t.isProxyIP,
    t.browserType,
    t.browserLanguage,
    t.paymentInstrumentType,
    t.cardType,
    t.cardNumberInputMethod,
    t.transactionDeviceType,
    t.transactionDeviceId,
    t.transactionIPaddress,
    t.ipState,
    t.ipPostcode,
    t.ipCountryCode,
    t.transactionScenario,
    t.transactionType,
    t.transactionMethod,

    ------------------------------------------------------------------
    -- 6. Account-level fields (from Account_Info)
    --
    -- Logic:
    --   - Kept as-is; NULLs here may be meaningful (e.g., missing address).
    --   - Useful for segmenting fraud risk by geography, tenure, etc.
    ------------------------------------------------------------------
    t.accountOwnerName,
    t.accountAddress,
    t.accountPostalCode,
    t.accountCity,
    t.accountState,
    t.accountCountry,
    t.accountOpenDate,
    t.accountAge,
    t.isUserRegistered,
    t.paymentInstrumentAgeInAccount,
    t.numPaymentRejects1dPerUser,

    ------------------------------------------------------------------
    -- 7. Fraud label
    --
    -- Fraud_Label meaning:
    --   0 = non-fraud (account not in Fraud_Transactions)
    --   1 = fraud     (txn within fraud window for that account)
    --   2 = pre-fraud/unknown (same fraud account, but outside window)
    --
    -- Logic:
    --   - Kept as-is. In later steps, you may:
    --       * drop label = 2 if you want a clean 0/1 dataset
    --       * or analyze them separately as a “watchlist” group.
    ------------------------------------------------------------------
    t.Fraud_Label
FROM dbo.Tagged AS t
WHERE
    ------------------------------------------------------------------
    -- 8. Row-level quality filters (this is the actual "preprocessing")
    --
    -- a) Require valid datetime:
    --      - If txn_datetime is NULL, the original date/time was invalid.
    --      - These rows are excluded from this clean view.
    --
    -- b) Require positive, non-NULL amounts:
    --      - NULL, 0, or negative amounts are removed.
    --      - This keeps Tagged_Processed focused on "normal" purchase
    --        transactions that make sense for fraud pattern analysis.
    --
    -- Note: the raw Tagged table is still untouched; this view is a
    -- filtered lens on top of it.
    ------------------------------------------------------------------
    t.txn_datetime IS NOT NULL
    AND t.transactionAmountUSD IS NOT NULL AND t.transactionAmountUSD > 0
    AND t.transactionAmount    IS NOT NULL AND t.transactionAmount    > 0;
GO
