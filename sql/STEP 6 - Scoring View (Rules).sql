CREATE OR ALTER VIEW dbo.vw_Score_Rules AS
SELECT
  tp.transactionID,          -- keeps the row identifiable
  tp.accountID,              -- lets you join to Account_Summary and do splits
  tp.Fraud_Label,            -- ground truth carried along for Step 10 evaluation
  (
      0.60 * CASE WHEN tp.cvvVerifyResult IN ('N','S','U') THEN 1.0 ELSE 0.0 END
      -- 'N' no match, 'S' should be present but missing, 'U' issuer uncertified:
      -- all are red flags → add 0.60 to the score

    + 0.50 * CASE WHEN tp.isProxyIP = 'TRUE' THEN 1.0 ELSE 0.0 END
      -- proxy/anonymized IPs correlate with fraud → +0.50

    + 0.40 * CASE WHEN tp.transactionAmountUSD >= 1000 THEN 1.0 ELSE 0.0 END
      -- large tickets carry higher loss/risk → +0.40 (tune threshold later)

    + 0.30 * CASE WHEN tp.transactionType = 'R' THEN 1.0 ELSE 0.0 END
      -- refunds (‘R’) often appear in abuse patterns → +0.30

    + 0.20 * CASE WHEN tp.localHour BETWEEN 0 AND 5 THEN 1.0 ELSE 0.0 END
      -- off-hours activity can be riskier → +0.20
  ) AS fraud_risk_score
FROM dbo.Tagged_Processed AS tp;
GO