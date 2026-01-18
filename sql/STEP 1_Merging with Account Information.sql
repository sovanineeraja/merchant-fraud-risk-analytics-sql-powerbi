-- Drop if the function already exists
IF OBJECT_ID('dbo.fn_FormatTime6', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_FormatTime6;
GO

-- Utility function: takes a time string and returns 6-digit hhmmss
CREATE FUNCTION dbo.fn_FormatTime6 (@timeStr NVARCHAR(50))
RETURNS CHAR(6)
AS
BEGIN
    -- Remove any spaces
    SET @timeStr = REPLACE(ISNULL(@timeStr, ''), ' ', '');

    -- If it's already 6 characters, just return it
    IF LEN(@timeStr) = 6
        RETURN @timeStr;

    -- If it's shorter, left pad with zeros
    IF LEN(@timeStr) < 6
        RETURN RIGHT('000000' + @timeStr, 6);

    -- If it's longer, take the last 6 characters (defensive)
    RETURN RIGHT(@timeStr, 6);
END;
GO


-- Drop old version
IF OBJECT_ID('dbo.Untagged_Transactions_Acct', 'U') IS NOT NULL
    DROP TABLE dbo.Untagged_Transactions_Acct;
GO

SELECT
    u.*,  -- all transaction-level columns

    -- account-level enrichment
    a.accountOwnerName,
    a.accountAddress,
    a.accountPostalCode,
    a.paymentInstrumentAgeInAccount,
    a.numPaymentRejects1dPerUser,
    a.accountCity,
    a.accountState,
    a.accountCountry,
    a.accountOpenDate,
    a.accountAge,
    a.isUserRegistered
INTO dbo.Untagged_Transactions_Acct
FROM dbo.Untagged_Transactions u
LEFT JOIN dbo.Account_Info a
    ON u.accountID = a.accountID;
GO

-- sanity-check
SELECT TOP 50 * FROM dbo.Untagged_Transactions_Acct;
