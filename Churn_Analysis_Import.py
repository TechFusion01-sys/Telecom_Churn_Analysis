import pandas as pd
import mysql.connector

df = pd.read_csv(r"E:\Power_BI\churn Analysis Project\Telco_customer_churn 2.csv")

analyze = df.describe()
print(analyze)
connect = mysql.connector.connect(host = "127.0.0.1", user = "root", password = "Pharmacology", database = "churn_analysis")
write_query = connect.cursor()

keep_columns = ["CustomerID", "Gender", "SeniorCitizen", "Partner",
"Dependents","TenureMonths","PhoneService","MultipleLines","InternetService","OnlineSecurity",
                "OnlineBackup","DeviceProtection",
"TechSupport","StreamingTV","StreamingMovies","Contract","PaperlessBilling","PaymentMethod","MonthlyCharges",
                "TotalCharges","ChurnLabel"]

write_query.execute("Drop table if exists churn_dataset")

creating_table = """create table churn_dataset(
CustomerID varchar(100),
Gender varchar(50),
SeniorCitizen varchar(30),
Partner varchar(30),
Dependents varchar(30),
TenureMonths int,
PhoneService varchar(30),
MultipleLines varchar(30),
InternetService varchar(30),
OnlineSecurity varchar(30),
OnlineBackup varchar(30),
DeviceProtection varchar(30),
TechSupport varchar(30),
StreamingTV varchar(30),
StreamingMovies varchar(30),
Contract varchar(50),
PaperlessBilling varchar(30),
PaymentMethod varchar(60),
MonthlyCharges float,
TotalCharges varchar(50),
ChurnLabel varchar(30))"""

write_query.execute(creating_table)

df1 = df[keep_columns].astype(object).where(pd.notnull(df), None)

data_change = [tuple(x) for x in df1.values]

insert_query = """ INSERT INTO churn_dataset (CustomerID, Gender, SeniorCitizen, Partner,
Dependents,TenureMonths,PhoneService,MultipleLines,InternetService,OnlineSecurity,OnlineBackup,DeviceProtection,
TechSupport,StreamingTV,StreamingMovies,Contract,PaperlessBilling,PaymentMethod,MonthlyCharges,TotalCharges,ChurnLabel)
Values (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) """

write_query.executemany(insert_query,data_change)
connect.commit()
print(f"following {write_query.rowcount} rows have been inserted ")
connect.close()







