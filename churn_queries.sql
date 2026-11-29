-- ============================================================
-- Customer Churn Prediction Project — SQL Queries
-- IBM/Kaggle Telco Customer Churn (extended) — MySQL
-- Author: Muhammad Shahan
--
-- Note: this file contains the analysis queries only. Table creation
-- and the raw data import are handled separately (see churn_dataset
-- schema / churn_prediction_pipeline.py).
-- ============================================================

USE churn_analysis;

-- 1. Data cleaning: TotalCharges arrived with blank strings for customers
--    with zero tenure (brand-new accounts with no bill yet). Fixing the
--    blanks before converting the column to a proper numeric type —
--    the same empty-string-vs-numeric trap hit on the Olist project.
SET SQL_SAFE_UPDATES = 0;

UPDATE churn_dataset
SET TotalCharges = '0'
WHERE TRIM(TotalCharges) = '' OR TotalCharges IS NULL;

SET SQL_SAFE_UPDATES = 1;

ALTER TABLE churn_dataset
MODIFY COLUMN TotalCharges DECIMAL(10,2);

-- Quick check that the conversion succeeded cleanly
SELECT CustomerID, TenureMonths, MonthlyCharges, TotalCharges
FROM churn_dataset
LIMIT 5;

-- ============================================================
-- Exploratory analysis — establishing ground-truth findings
-- independently of the model, in the order they were investigated
-- ============================================================

-- 2. Gender check — an early hypothesis that turned out to be a
--    near-flat, "not the driver" result (a useful negative finding)
SELECT COUNT(*), Gender,
       SUM(TenureMonths),
       AVG(TenureMonths)
FROM churn_dataset
GROUP BY Gender;

-- Same check split by churn outcome, to see if gender interacts with churn
SELECT COUNT(*), Gender, SUM(TenureMonths), AVG(TenureMonths)
FROM churn_dataset
WHERE ChurnLabel = 'Yes'
GROUP BY Gender;

SELECT COUNT(*), Gender, SUM(TenureMonths), AVG(TenureMonths)
FROM churn_dataset
WHERE ChurnLabel = 'No'
GROUP BY Gender;

-- 3. Churn rate by contract type — the project's strongest single finding.
--
--    NOTE ON A BUG WORTH KEEPING FOR REFERENCE: an earlier version of this
--    query added ChurnLabel to the GROUP BY alongside Contract. That
--    pre-splits each contract into a pure "Yes" bucket and a pure "No"
--    bucket, so the rate inside each bucket is trivially 100% or 0% —
--    not a real churn rate. The fix is to group by Contract ONLY, and let
--    the CASE WHEN inside SUM() do the Yes/No split within each group.
SELECT Contract,
       COUNT(*) AS total_customers,
       SUM(CASE WHEN ChurnLabel = 'Yes' THEN 1 ELSE 0 END) AS churned,
       ROUND(SUM(CASE WHEN ChurnLabel = 'Yes' THEN 1 ELSE 0 END) * 100.0
             / COUNT(*), 2) AS churn_rate_pct,
       ROUND(AVG(TenureMonths), 0) AS avg_tenure_months
FROM churn_dataset
GROUP BY Contract
ORDER BY churn_rate_pct DESC;
-- Result: Month-to-month 42.71% | One year 11.27% | Two year 2.83%

-- 4. Verifying the MonthlyCharges direction directly in SQL, after the
--    model's coefficient for this feature came back with a sign that
--    contradicted expectation (see churn_coefficients / multicollinearity
--    discussion in the report). This query is the ground truth.
SELECT ChurnLabel,
       ROUND(AVG(MonthlyCharges), 2) AS avg_monthly_charges,
       COUNT(*) AS customers
FROM churn_dataset
GROUP BY ChurnLabel;
-- Result: Yes -> 74.44   |   No -> 61.27

-- 5. Extra-charges check (TotalCharges vs. MonthlyCharges), an early
--    exploratory angle on billing before the Contract finding took over
--    as the clearer story
SELECT Gender,
       ROUND(SUM(TotalCharges - MonthlyCharges), 2) AS extra_charges
FROM churn_dataset
WHERE ChurnLabel = 'Yes'
GROUP BY Gender;

SELECT Gender,
       ROUND(SUM(TotalCharges - MonthlyCharges), 2) AS extra_charges
FROM churn_dataset
WHERE ChurnLabel = 'No'
GROUP BY Gender;

-- ============================================================
-- Model output tables — created and populated from Python
-- (see churn_prediction_pipeline.py for the CREATE TABLE + INSERT logic)
-- ============================================================

-- 6. churn_predictions — one row per test-set customer: actual outcome,
--    predicted outcome, and predicted churn probability. This is the
--    table the dashboard's High Risk Churn card and confusion matrix
--    are built from.
-- Structure (populated by Python):
--   CustomerID VARCHAR(20), Actual_Churn INT, Predicted_Churn INT,
--   Churn_Probability DECIMAL(6,4)

-- Confusion matrix, computed directly from the predictions table —
-- a second, independent check against the numbers scikit-learn reported
SELECT
    SUM(CASE WHEN Actual_Churn = 1 AND Predicted_Churn = 1 THEN 1 ELSE 0 END) AS true_positive,
    SUM(CASE WHEN Actual_Churn = 1 AND Predicted_Churn = 0 THEN 1 ELSE 0 END) AS false_negative,
    SUM(CASE WHEN Actual_Churn = 0 AND Predicted_Churn = 1 THEN 1 ELSE 0 END) AS false_positive,
    SUM(CASE WHEN Actual_Churn = 0 AND Predicted_Churn = 0 THEN 1 ELSE 0 END) AS true_negative
FROM churn_predictions;

-- High-risk customer list — the operational output a retention team
-- would actually work from, ranked by predicted probability
SELECT CustomerID, Churn_Probability
FROM churn_predictions
WHERE Predicted_Churn = 1
ORDER BY Churn_Probability DESC;

-- 7. churn_coefficients — one row per model feature: coefficient and
--    absolute coefficient, ranked by strength (populated by Python).
-- Structure: feature VARCHAR(60), coefficient DECIMAL(10,6),
--            abs_coefficient DECIMAL(10,6)
SELECT * FROM churn_coefficients
ORDER BY abs_coefficient DESC
LIMIT 10;

-- 8. churn_key_drivers — a small, curated table pairing the cleanest,
--     most interpretable drivers with their real SQL-verified churn
--     rates. Built specifically to avoid displaying raw model
--     coefficients (some of which, like MonthlyCharges, are distorted by
--     multicollinearity) directly on the dashboard.
CREATE TABLE churn_key_drivers AS
SELECT 'Month-to-month Contract' AS driver, 42.71 AS actual_churn_rate_pct, 'High Risk' AS risk_level
UNION ALL SELECT 'One Year Contract', 11.27, 'Medium Risk'
UNION ALL SELECT 'Two Year Contract', 2.83, 'Low Risk'
UNION ALL SELECT 'Fiber Optic Internet',
    (SELECT ROUND(SUM(CASE WHEN ChurnLabel = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
     FROM churn_dataset WHERE InternetService = 'Fiber optic'), 'High Risk'
UNION ALL SELECT 'No Dependents',
    (SELECT ROUND(SUM(CASE WHEN ChurnLabel = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2)
     FROM churn_dataset WHERE Dependents = 'No'), 'Medium Risk';

SELECT * FROM churn_key_drivers ORDER BY actual_churn_rate_pct DESC;
