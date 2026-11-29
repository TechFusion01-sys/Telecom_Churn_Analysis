import pandas as pd
import mysql.connector

conn = mysql.connector.connect(host="127.0.0.1",user="root",password="Pharmacology",database="churn_analysis")
df = pd.read_sql("select * from churn_dataset", conn)

#print(f"Length of Dataframe: {len(df)}, have been loaded into Python Successfully!")
#print(df.shape)
#print(df.dtypes)

df_modelling = df.drop(columns=["CustomerID"])
df_modelling["Churn"] = df_modelling["ChurnLabel"].map({"Yes":1, "No":0})
df_modelling = df_modelling.drop(columns=["ChurnLabel"])

df_modelling = pd.get_dummies(df_modelling, drop_first=True)
# print(df_modelling.columns.tolist())
# print(df_modelling.shape)

X = df_modelling.drop(columns=["Churn"])
y = df_modelling["Churn"]

from sklearn.model_selection import train_test_split

X_train, X_test, y_train, y_test = train_test_split(X, y, test_size= 0.2, random_state=42, stratify=y)

# print(X_train.shape, X_test.shape)

from sklearn.preprocessing import StandardScaler

scalar = StandardScaler()
X_train_scaled = scalar.fit_transform(X_train)
X_test_scaled = scalar.transform(X_test)

from sklearn.linear_model import LogisticRegression

model = LogisticRegression(max_iter=1000,class_weight="balanced")
model.fit(X_train_scaled, y_train)

y_pred = model.predict(X_test_scaled)

from sklearn.metrics import confusion_matrix, classification_report

print(confusion_matrix(y_test,y_pred))
print(classification_report(y_test,y_pred))

import numpy as np

coefficients = pd.DataFrame({
    'feature': X.columns,
    'coefficient': model.coef_[0]
})


coefficients["abs_coefficient"] = coefficients["coefficient"].abs()
coefficients = coefficients.sort_values('abs_coefficient', ascending=False)
# coefficients1 = coefficients.drop(columns = ["TotalCharges"])
# print(coefficients1)

if 'TotalCharges' in coefficients['feature'].values:
    coefficients1 = coefficients[coefficients['feature'] != 'TotalCharges']
else:
    coefficients1 = coefficients[~coefficients['feature'].str.startswith('TotalCharges')]

# print(coefficients1)

y_proba = model.predict_proba(X_test_scaled)[:, 1]

results = pd.DataFrame({
    'CustomerID': df.loc[X_test.index, 'CustomerID'].values,
    'Actual_Churn': y_test.values,
    'Predicted_Churn': y_pred,
    'Churn_Probability': y_proba.round(4)
})

# print(results.head(10))

cursor = conn.cursor()
cursor.execute("DROP TABLE IF EXISTS churn_predictions")
cursor.execute("""
    CREATE TABLE churn_predictions (
        CustomerID VARCHAR(20),
        Actual_Churn INT,
        Predicted_Churn INT,
        Churn_Probability DECIMAL(6,4)
    )
""")

data = [tuple(x) for x in results.astype(object).where(pd.notnull(results), None).values]
insert_query = """
    INSERT INTO churn_predictions (CustomerID, Actual_Churn, Predicted_Churn, Churn_Probability)
    VALUES (%s, %s, %s, %s)
"""
cursor.executemany(insert_query, data)
conn.commit()
print(f"Saved {cursor.rowcount} rows to MySQL table: churn_predictions")

cursor = conn.cursor()
cursor.execute("DROP TABLE IF EXISTS churn_coefficients")
cursor.execute("""
    CREATE TABLE churn_coefficients (
        feature VARCHAR(60),
        coefficient DECIMAL(10,6),
        abs_coefficient DECIMAL(10,6)
    )
""")

data = [tuple(x) for x in coefficients.astype(object).where(pd.notnull(coefficients), None).values]

insert_query = """
    INSERT INTO churn_coefficients (feature, coefficient, abs_coefficient)
    VALUES (%s, %s, %s)
"""
cursor.executemany(insert_query, data)
conn.commit()
print(f"Saved {cursor.rowcount} rows to MySQL table: churn_coefficients")