# Telecom Customer Churn Analysis

An end-to-end analysis of telecom customer churn using **MySQL**, **Python (pandas and scikit-learn)**, and **Power BI**. The project explores patterns associated with churn and builds a Logistic Regression model to identify customers at higher risk.

> **Project scope:** This is a portfolio analysis of a historical public dataset. The model is not validated for production use and its results should not be interpreted as causal evidence.

## Business questions

1. Which customer characteristics and services are associated with churn?
2. Can a model identify customers who may be at risk, so a retention team can investigate and prioritize outreach?

The first question is addressed with SQL analysis. The second is explored with a Logistic Regression classifier and a Power BI dashboard.

## Dataset

The project uses the **IBM Telco Customer Churn** dataset (an extended version obtained via Kaggle), containing 7,043 customer records covering demographics, services, contract terms, billing, tenure, and churn status. The dataset contains 1,869 churned customers (26.5%).

The source is described here as the project README originally identified it; add the exact Kaggle dataset page and version if you redistribute or reproduce this analysis.

## Key finding

Contract type has the largest churn-rate difference in the descriptive analysis:

| Contract type | Churn rate | Average tenure (months) |
| --- | ---: | ---: |
| Month-to-month | 42.71% | 18 |
| One year | 11.27% | 42 |
| Two year | 2.83% | 57 |

These are **observed associations**, not proof that changing a customer's contract will prevent churn. Contract type may be related to other customer and service characteristics.

![Churn analysis overview](https://github.com/user-attachments/assets/98030c14-aef8-450e-91d7-a4eba310a304)

## Method

### 1. Data preparation (Python / MySQL)

A Python/pandas import script loads the data into a MySQL `churn_dataset` table. `TotalCharges` contains blank values for some zero-tenure customers; the SQL analysis addresses these values during preparation. See `churn_queries.sql` for the cleaning and analysis queries.

![Data preparation](https://github.com/user-attachments/assets/0ba0b591-54da-46e9-9836-effcd404426e)

### 2. Exploratory analysis (SQL)

SQL queries compare churn across contract type, tenure, gender, service add-ons, and monthly charges. The analysis found little difference by gender and a marked difference by contract type.

![SQL analysis](https://github.com/user-attachments/assets/28fea13a-c248-484b-818a-19d0b54597a3)

![SQL analysis](https://github.com/user-attachments/assets/a7400f11-ea50-4b3f-8e28-f57602c2321f)

![SQL analysis](https://github.com/user-attachments/assets/45c9021c-f4fa-43ef-adb0-37aaa7a9672e)

### 3. Modeling (Python / scikit-learn)

The pipeline one-hot encodes categorical features (`pd.get_dummies`, `drop_first=True`), creates an 80/20 stratified train/test split, and standardizes numeric features using a scaler fit on the training data. It trains Logistic Regression and uses `class_weight='balanced'` to address the lower representation of churners in the training data.

![Modeling workflow](https://github.com/user-attachments/assets/09454eb3-8117-438a-a5da-61dfcc667eda)

### 4. Model check and predictions

A SQL comparison of average monthly charges by churn status was used to investigate an initially unexpected model coefficient for `MonthlyCharges`. This comparison is a descriptive check only: averages do not control for the other features in a multivariable model and do not, on their own, establish that a coefficient is erroneous.

![Monthly charges verification](https://github.com/user-attachments/assets/434ac226-66ac-451c-829a-d53fd7850643)

![Monthly charges verification](https://github.com/user-attachments/assets/3104a390-e914-4351-afa4-397cbe12914e)

Predicted classes and churn probabilities for the test-set customers are written to a MySQL `churn_predictions` table, which supplies the dashboard's prediction-related visuals.

![Prediction table](https://github.com/user-attachments/assets/37b453a7-33aa-4a6d-827d-3b6042709ae3)

### 5. Power BI dashboard

The single-page dashboard presents customer and churn KPIs, churn rates by contract, churn drivers, monthly-spend comparisons, and model results.

![Power BI dashboard](https://github.com/user-attachments/assets/44bd0614-de08-42f6-8532-16906525a65a)

![Dashboard KPIs](https://github.com/user-attachments/assets/ae822db0-fbcd-4727-a16c-7aab49bd8ba4)

## Model results

The reported holdout confusion matrix covers 1,409 customers:

| Actual \ Predicted | Predicted churn | Predicted stay | Total |
| --- | ---: | ---: | ---: |
| Actually churned | 292 | 82 | 374 |
| Actually stayed | 280 | 755 | 1,035 |
| **Total** | **572** | **837** | **1,409** |

From this matrix, the model has approximately **78% recall** (292/374), **73% specificity** (755/1,035), and **51% precision** (292/572). In this test set, it identifies many actual churners, but 280 customers predicted to churn did not churn. Outreach decisions therefore involve a trade-off between missed churners and the cost of contacting customers who would stay.

The README does not report cross-validation, a time-based holdout, probability calibration, or a business-cost-based threshold analysis. Treat these metrics as results from one stratified holdout split—not a guarantee of future performance.

## Limitations and responsible interpretation

- **Historical, single-source data:** Results may not transfer to a different provider, market, or time period. The precise dataset edition and download link should be recorded for reproducibility.
- **Association is not causation:** Descriptive churn rates and model coefficients do not show that a feature causes churn or that changing it will prevent churn.
- **Limited validation:** The reported evaluation uses one train/test split. Repeated cross-validation and a time-based evaluation would provide stronger evidence of stability and future-facing performance.
- **Threshold and risk-band details:** The README does not define the probability cutoff for a “high risk” customer or document a threshold chosen from retention costs. These should be specified before using scores to prioritize real outreach.
- **Precision and intervention costs:** At the reported operating point, about half of predicted churners in the holdout set actually churned. The project does not quantify outreach cost, retention benefit, or the impact of an intervention.
- **Probability quality and drift:** The README does not report probability calibration or ongoing monitoring. A probability score should not be treated as a calibrated individual likelihood without testing, and model performance may change over time.
- **Reproducibility details:** The README does not specify the random seed, full feature list, dependency versions, database schema/setup, or the exact dataset version. Record these details to make results independently reproducible.
- **Privacy and operational readiness:** The workflow writes customer-level predictions to MySQL. Use appropriate access controls and data-protection practices; this demonstration does not include production security, monitoring, or governance controls.

## Repository contents

| File or directory | Description |
| --- | --- |
| `Churn_Prediction_Report.docx` | Written report with findings, interpretation, recommendations, limitations, and supporting evidence |
| `churn_queries.sql` | SQL cleaning and analysis queries, including contract churn rates and the `MonthlyCharges` check |
| `churn_Analysis_Analyze.py` | Python model pipeline and prediction export to MySQL |
| `images/` | Screenshots used in the project documentation |
| Power BI dashboard | Interactive dashboard described above; include the `.pbix` file in the repository if you want others to open and inspect it |

## Reproducing the analysis

The project uses MySQL, Python (pandas and scikit-learn), and Power BI (DAX). To reproduce it, obtain the same dataset edition, configure a local MySQL database, install the Python dependencies used by the script, and run the data import, SQL analysis, and model pipeline in the appropriate order. Connect Power BI to the resulting tables to refresh the dashboard.

The repository documentation does not currently list exact dependency versions, database credentials/configuration, or a Power BI file path. Do not commit credentials or personal data; configure database access locally and document the required environment variables and schema before sharing a runnable setup.

## Author

**Muhammad Shahan**

**Tools:** MySQL · Python (pandas, scikit-learn) · Power BI (DAX)
