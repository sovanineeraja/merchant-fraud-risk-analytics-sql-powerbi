# merchant-fraud-risk-analytics-sql-powerbi
End-to-end merchant fraud risk analytics pipeline built in SQL Server and Power BI for transaction tagging, feature engineering, risk scoring, and threshold-based evaluation.

## Project Overview
This project demonstrates an end-to-end fraud risk analytics workflow for merchant transactions.
The goal is to identify high-risk transactions and accounts using SQL-based feature engineering,
rule-based risk scoring, and evidence-driven evaluation metrics.

## Business Problem
Merchants face financial losses and operational costs due to fraudulent transactions.
Manual reviews are expensive and reactive.

This project focuses on:
- Identifying risky transactions early
- Prioritizing reviews using risk scores
- Setting data-driven alert thresholds

## Pipeline Steps
1. Ingest raw transaction and account data
2. Tag transactions with fraud labels
3. Clean and preprocess data using SQL views
4. Engineer transaction- and account-level features
5. Build rule-based fraud risk scores
6. Split data into training and testing sets
7. Evaluate performance using precision, recall, lift, and thresholds
8. Visualize insights in Power BI dashboards

## Project Pipeline

### 1. Data Preparation
- Load raw transaction and account data into SQL Server
- Create base tables and staging views

### 2. Account Enrichment
- Merge transactions with account-level attributes
- Normalize country, state, and device fields

### 3. Transaction Tagging
- Create a `Fraud_Label`:
  - `0` = Non-fraud
  - `1` = Fraud
  - `2` = Unknown / pre-fraud

### 4. Preprocessing
- Clean nulls and inconsistent values
- Standardize timestamps and monetary fields
- Create analytics-ready views

### 5. Transaction History
- Store cleaned transactions in a historical fact table
- Enable time-based and trend analysis

### 6. Account-Level Feature Engineering
- Aggregate transactions into account-level risk features:
  - Transaction volume & spend
  - Fraud rates
  - Velocity & recency metrics
  - Device and IP diversity

### 7. Rule-Based Risk Scoring
- Build a transparent scoring model using fraud rules:
  - CVV failures
  - Proxy IP usage
  - High transaction amounts
  - Night-time activity
- Generate a numeric fraud risk score per transaction

### 8. Batch Scoring
- Split data into training and testing sets
- Apply scoring logic to unseen transactions
- Materialize predictions for evaluation

### 9. Evaluation & Threshold Analysis
- Compute precision, recall, F1, and lift
- Identify optimal alert thresholds
- Evaluate performance at transaction and account levels

## Tech Stack
- SQL Server (T-SQL, views, CTEs, aggregations)
- Power BI (dashboards, KPIs, drilldowns)
- GitHub (version control and documentation)


## Author
**Neeraja Sovani**

