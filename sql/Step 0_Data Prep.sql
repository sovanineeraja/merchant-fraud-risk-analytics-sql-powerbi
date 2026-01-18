-- Drop if it already exists
IF OBJECT_ID('dbo.Transaction_History', 'U') IS NOT NULL
    DROP TABLE dbo.Transaction_History;
GO

-- Create an empty Transaction_History table
-- (copy columns from Untagged_Transactions + a label column)

SELECT TOP 0 u.*,
       CAST(NULL AS tinyint) AS Fraud_Label -- 0=non-fraud, 1=fraud, 2=pre-fraud
INTO dbo.Transaction_History
FROM dbo.Untagged_Transactions u;
GO