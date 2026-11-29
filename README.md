Customer Churn Prediction

Identifying why telecom customers leave, and predicting which ones are likely to leave next — using SQL, Python (Logistic Regression), and Power BI.
The Business Question:

Retaining an existing customer is generally far cheaper than acquiring a replacement, but retention effort is wasted if it isn't targeted. This project answers two connected questions: which customer characteristics actually drive churn and can individual at-risk customers be flagged early enough for the business to act?

The first question is descriptive and answered in SQL. The second is predictive and needs a model — a customer-level risk score a retention team can actually work from, not just a group-level statistic.

Key Finding:

Of 7,043 customers, 1,869 (26.5%) churned — and the single strongest driver by far is contract type. Month-to-month customers churn at 42.7%, compared to 11.3% on one-year contracts and just 2.8% on two-year contracts — a roughly 15x gap between the highest- and lowest-risk groups. Churned customers also paid noticeably more per month on average ($74.44 vs. $61.27), pointing to a specific exposed segment: higher-spending customers on flexible, no-commitment contracts.

<img width="605" height="337" alt="image" src="https://github.com/user-attachments/assets/98030c14-aef8-450e-91d7-a4eba310a304" />
Churn Analysis Predictions Dashboard

Dataset:

IBM Telco Customer Churn (extended version, via Kaggle) — 7,043 customer records covering demographics, subscribed services (internet, phone, streaming, tech support), contract terms, billing, tenure and a ChurnLabel column indicating whether each customer left.

Approach
1. Data preparation (SQL / MySQL)

Imported via a Python/pandas script into a churn_dataset table. The TotalCharges column arrived with blank strings for customers with zero tenure (brand-new accounts with no bill yet) — these were set to 0 before converting the column from text to DECIMAL, the same empty-string-vs-numeric issue hit on an earlier project.

<img width="445" height="197" alt="image" src="https://github.com/user-attachments/assets/0ba0b591-54da-46e9-9836-effcd404426e" />

2. Exploratory analysis (SQL)

Calculated churn rate directly across contract type, tenure, gender, service add-ons and monthly charges, to establish ground-truth patterns independently of any model. Gender came back essentially flat between churned and retained customers — a useful negative result that ruled out demographics as the driver and pointed attention toward contract and billing instead.

<img width="622" height="251" alt="image" src="https://github.com/user-attachments/assets/28fea13a-c248-484b-818a-19d0b54597a3" />

<img width="557" height="162" alt="image" src="https://github.com/user-attachments/assets/a7400f11-ea50-4b3f-8e28-f57602c2321f" />
<img width="589" height="191" alt="image" src="https://github.com/user-attachments/assets/45c9021c-f4fa-43ef-adb0-37aaa7a9672e" />


3. Modeling (Python / scikit-learn)
One-hot encoded categorical features (pd.get_dummies, drop_first=True)
Split 80/20 into train/test sets, stratified on the target
Standardized numeric features with StandardScaler, fit on the training set only
Trained a Logistic Regression model, first without class weighting, then with class_weight='balanced' after the first version under-caught real churners

<img width="623" height="219" alt="image" src="https://github.com/user-attachments/assets/09454eb3-8117-438a-a5da-61dfcc667eda" />

4. Model verification (SQL)

The model's coefficient for MonthlyCharges initially pointed the wrong direction — implying higher bills reduce churn. A direct SQL average confirmed the opposite is true, tracing the discrepancy to multicollinearity: MonthlyCharges, TotalCharges, and several service-addon features all overlap, since total charges is roughly monthly charges × tenure. Rather than trust the raw coefficient, a curated churn_key_drivers table was built from SQL-verified rates instead.

<img width="527" height="241" alt="image" src="https://github.com/user-attachments/assets/434ac226-66ac-451c-829a-d53fd7850643" />


<img width="563" height="193" alt="image" src="https://github.com/user-attachments/assets/3104a390-e914-4351-afa4-397cbe12914e" />
MonthlyCharges verification

5. Predictions saved back to MySQL

Predicted outcome and churn probability for every test-set customer were written to a churn_predictions table, which feeds the dashboard's confusion matrix and High Risk Churn card.

<img width="527" height="220" alt="image" src="https://github.com/user-attachments/assets/37b453a7-33aa-4a6d-827d-3b6042709ae3" />
churn_predictions table

6. Visualization (Power BI)

Connected directly to the MySQL prediction tables and built a single-page interactive dashboard: KPIs, churn rate by contract, top churn drivers, an average-monthly-spend comparison, and the model's confusion matrix.

Results

Churn rate by contract type:

Contract Type	Churn Rate	Avg. Tenure (months)
Month-to-month	42.71%	18
One year	11.27%	42
Two year	2.83%	57

Confusion matrix (test set, 1,409 customers):

Actual \ Predicted	Predicted: Churned	Predicted: Stayed	Total
Actually churned	292	82	374
Actually stayed	280	755	1,035

The model catches 78% of actual churners (recall) and correctly clears 73% of loyal customers (specificity), at 51% precision. This is a deliberate trade-off: the first version, without class weighting, achieved higher precision (65%) but only 58% recall. Since missing a churner is judged costlier than an unnecessary retention offer, the model was tuned toward catching more real churners at the cost of more false alarms.

Power BI dashboard:

The dashboard follows an F-pattern layout: KPI cards across the top (Total Customers, Lost Customers, Churn Rate, Model Recall, High Risk Churn), supporting charts in the row below (churn rate by contract, top churn drivers, average monthly spend churned vs. stayed), and the confusion matrix — relabeled from raw 0/1 to "Churned"/"Stayed" — at the bottom. Contract, Tech Support, and Tenure slicers let a viewer filter the whole page by segment.

<img width="687" height="380" alt="image" src="https://github.com/user-attachments/assets/44bd0614-de08-42f6-8532-16906525a65a" />


<img width="419" height="126" alt="image" src="https://github.com/user-attachments/assets/ae822db0-fbcd-4727-a16c-7aab49bd8ba4" />


What's in this repo:
File	Description
Churn_Prediction_Report.docx	Full written report — executive summary, findings, model interpretation, recommendations, limitations and SQL/Python evidence
churn_queries.sql	Analysis queries: data cleaning, churn-rate-by-contract, the MonthlyCharges verification query, and the churn_key_drivers table
churn_Analysis_Analyze.py	Full Python pipeline: encoding, train/test split, scaling, Logistic Regression training, evaluation, and writing predictions back to MySQL
images/	Screenshots used in this README
Power BI dashboard	Interactive KPIs, churn drivers, contract-level churn rates, and the model confusion matrix


Tools: MySQL · Python (pandas, scikit-learn) · Power BI (DAX)
Author: Muhammad Shahan
