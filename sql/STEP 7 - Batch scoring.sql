
 -- Creating Train and Test split (by accountID)

--create TRAINING (≈70%)

IF OBJECT_ID('dbo.Tagged_Training','U') IS NOT NULL DROP TABLE dbo.Tagged_Training;
SELECT *
INTO dbo.Tagged_Training
FROM dbo.Tagged_Processed
WHERE ABS(CHECKSUM(accountID)) % 100 <= 70;

-- create TESTING (≈30%)
IF OBJECT_ID('dbo.Tagged_Testing','U') IS NOT NULL DROP TABLE dbo.Tagged_Testing;
SELECT *
INTO dbo.Tagged_Testing
FROM dbo.Tagged_Processed
WHERE ABS(CHECKSUM(accountID)) % 100 > 70;
GO

 -- Materialize predictions for TEST (join to Tagged_Testing)--------------------------------------------- */

IF OBJECT_ID('dbo.Predict_Score','U') IS NOT NULL DROP TABLE dbo.Predict_Score;
SELECT
  s.transactionID,
  s.accountID,
  s.Fraud_Label,        -- ground truth (use 0/1 for eval; 2 = pre-fraud/unknown)
  s.fraud_risk_score    -- your rules-based score from vw_Score_Rules
INTO dbo.Predict_Score
FROM dbo.vw_Score_Rules AS s
JOIN dbo.Tagged_Testing AS t
  ON t.transactionID = s.transactionID;   -- keeps only TEST rows
GO

 -- Quick sanity checks
-- Row counts
SELECT
  all_txn   = (SELECT COUNT(*) FROM dbo.Tagged_Processed),
  train_txn = (SELECT COUNT(*) FROM dbo.Tagged_Training),
  test_txn  = (SELECT COUNT(*) FROM dbo.Tagged_Testing),
  scored_test = (SELECT COUNT(*) FROM dbo.Predict_Score);

-- Top risky TEST transactions
SELECT TOP 10 *
FROM dbo.Predict_Score
ORDER BY fraud_risk_score DESC;
