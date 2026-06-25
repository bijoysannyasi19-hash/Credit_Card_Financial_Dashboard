import pandas as pd
import numpy as np
from sklearn.preprocessing import StandardScaler
from sklearn.ensemble import IsolationForest
import os

def main():
    print("Starting Data Processing...")
    # 1. Load raw credit card and customer datasets
    # Define file paths
    credit_card_file = 'credit_card.csv'
    customer_file = 'customer.csv'
    
    # Also load the additional files to get the complete dataset
    cc_add_file = 'cc_add.csv'
    cust_add_file = 'cust_add.csv'

    print("Loading datasets...")
    df_cc = pd.read_csv(credit_card_file)
    df_cust = pd.read_csv(customer_file)
    
    # Append additional data if available
    if os.path.exists(cc_add_file):
        df_cc_add = pd.read_csv(cc_add_file)
        df_cc = pd.concat([df_cc, df_cc_add], ignore_index=True)
        
    if os.path.exists(cust_add_file):
        df_cust_add = pd.read_csv(cust_add_file)
        df_cust = pd.concat([df_cust, df_cust_add], ignore_index=True)

    print("Initial shapes:", df_cc.shape, df_cust.shape)

    # 2. Handle missing values, duplicates, and incorrect data types
    print("Cleaning data...")
    # Drop completely duplicated rows
    df_cc.drop_duplicates(inplace=True)
    df_cust.drop_duplicates(inplace=True)

    # Handle missing values: Forward fill or fill with median/mode depending on column
    # For numeric columns, fill with median. For categorical, fill with mode.
    for col in df_cc.columns:
        if df_cc[col].dtype in ['float64', 'int64']:
            df_cc[col] = df_cc[col].fillna(df_cc[col].median())
        else:
            df_cc[col] = df_cc[col].fillna(df_cc[col].mode()[0])

    for col in df_cust.columns:
        if df_cust[col].dtype in ['float64', 'int64']:
            df_cust[col] = df_cust[col].fillna(df_cust[col].median())
        else:
            df_cust[col] = df_cust[col].fillna(df_cust[col].mode()[0])

    # Standardize data types
    df_cc['Week_Start_Date'] = pd.to_datetime(df_cc['Week_Start_Date'], format='%d-%m-%Y', errors='coerce')
    df_cc['Client_Num'] = df_cc['Client_Num'].astype(str)
    df_cust['Client_Num'] = df_cust['Client_Num'].astype(str)

    # 3. Customer Segmentation (RFM Analysis)
    print("Performing RFM Analysis...")
    # Calculate Recency: Assuming current date is max date in dataset
    max_date = df_cc['Week_Start_Date'].max()
    
    # Aggregate at Client Level
    rfm = df_cc.groupby('Client_Num').agg({
        'Week_Start_Date': lambda x: (max_date - x.max()).days, # Recency
        'Client_Num': 'count', # Frequency (number of weeks/transactions)
        'Total_Trans_Amt': 'sum' # Monetary
    }).rename(columns={'Week_Start_Date': 'Recency', 
                       'Client_Num': 'Frequency', 
                       'Total_Trans_Amt': 'Monetary'})

    # Calculate RFM Scores (Quantiles)
    # Higher recency is worse, higher frequency/monetary is better
    r_labels = range(4, 0, -1)
    f_labels = range(1, 5)
    m_labels = range(1, 5)
    
    # Using qcut with duplicates handling (drop)
    try:
        r_quartiles = pd.qcut(rfm['Recency'], q=4, labels=r_labels, duplicates='drop')
    except:
        r_quartiles = 1 # Fallback if variance is 0
        
    try:
        f_quartiles = pd.qcut(rfm['Frequency'], q=4, labels=f_labels, duplicates='drop')
    except:
        f_quartiles = 1
        
    try:
        m_quartiles = pd.qcut(rfm['Monetary'], q=4, labels=m_labels, duplicates='drop')
    except:
        m_quartiles = 1

    rfm['R'] = r_quartiles
    rfm['F'] = f_quartiles
    rfm['M'] = m_quartiles

    # RFM Score as a sum of individual scores
    rfm['RFM_Score'] = rfm[['R', 'F', 'M']].sum(axis=1)

    # Segment classification based on RFM Score
    def segment_customer(df):
        if df['RFM_Score'] >= 10:
            return 'Champions'
        elif 8 <= df['RFM_Score'] < 10:
            return 'Loyalists'
        elif 6 <= df['RFM_Score'] < 8:
            return 'Potential Loyalists'
        elif 4 <= df['RFM_Score'] < 6:
            return 'At Risk'
        elif 3 <= df['RFM_Score'] < 4:
            return 'Dormant'
        else:
            return 'Lost'

    rfm['Customer_Segment'] = rfm.apply(segment_customer, axis=1)
    
    # Merge RFM back to Customer Dimension
    df_cust = pd.merge(df_cust, rfm[['Customer_Segment', 'Recency', 'Frequency', 'Monetary']], 
                       on='Client_Num', how='left')

    # 4. Fraud Detection (Isolation Forest)
    print("Running Anomaly/Fraud Detection...")
    # Select features for fraud detection
    fraud_features = ['Total_Trans_Amt', 'Total_Trans_Vol', 'Avg_Utilization_Ratio', 'Total_Revolving_Bal']
    X = df_cc[fraud_features].copy()
    
    # Scale features
    scaler = StandardScaler()
    X_scaled = scaler.fit_transform(X)
    
    # Isolation Forest for Anomaly Detection
    # contamination = 0.02 assumes ~2% of transactions might be suspicious
    iso_forest = IsolationForest(n_estimators=100, contamination=0.02, random_state=42)
    df_cc['Is_Suspicious'] = iso_forest.fit_predict(X_scaled)
    
    # Map -1 (anomaly) to 1 (Suspicious), and 1 (normal) to 0 (Not Suspicious)
    df_cc['Is_Suspicious'] = df_cc['Is_Suspicious'].map({-1: 1, 1: 0})
    
    # Calculate a proxy Risk Score based on anomaly score
    # Lower score from decision_function means more abnormal
    scores = iso_forest.decision_function(X_scaled)
    # Normalize score to 0-100 where 100 is highest risk
    min_score, max_score = scores.min(), scores.max()
    df_cc['Fraud_Risk_Score'] = 100 - (((scores - min_score) / (max_score - min_score)) * 100)
    
    # Rule-based augmentation
    # High revolving balance with high utilization could be a risk factor
    rule_suspicious = (df_cc['Total_Revolving_Bal'] > 2000) & (df_cc['Avg_Utilization_Ratio'] > 0.8)
    df_cc.loc[rule_suspicious, 'Is_Suspicious'] = 1
    df_cc.loc[rule_suspicious, 'Fraud_Risk_Score'] = df_cc.loc[rule_suspicious, 'Fraud_Risk_Score'].apply(lambda x: max(x, 85.0))

    # 5. Export to Star Schema
    print("Exporting Star Schema CSVs...")
    os.makedirs('star_schema_output', exist_ok=True)
    
    # Dim_Customer
    dim_customer_cols = ['Client_Num', 'Customer_Age', 'Gender', 'Dependent_Count', 'Education_Level', 
                         'Marital_Status', 'Customer_Job', 'Income', 'Cust_Satisfaction_Score', 
                         'Customer_Segment', 'Recency', 'Frequency', 'Monetary']
    dim_customer = df_cust[dim_customer_cols]
    dim_customer.to_csv('star_schema_output/Dim_Customer.csv', index=False)
    
    # Dim_Geography
    dim_geo_cols = ['Client_Num', 'state_cd', 'Zipcode']
    dim_geo = df_cust[dim_geo_cols]
    dim_geo.to_csv('star_schema_output/Dim_Geography.csv', index=False)
    
    # Dim_Card
    dim_card_cols = ['Client_Num', 'Card_Category', 'Credit_Limit', 'Annual_Fees']
    dim_card = df_cc[dim_card_cols].drop_duplicates(subset=['Client_Num'])
    dim_card.to_csv('star_schema_output/Dim_Card.csv', index=False)
    
    # Fact_Transactions
    # Generating a mock Transaction ID since there isn't one
    df_cc['Transaction_ID'] = ['TXN' + str(i).zfill(8) for i in range(1, len(df_cc) + 1)]
    fact_cols = ['Transaction_ID', 'Client_Num', 'Week_Start_Date', 'Qtr', 'current_year', 
                 'Total_Revolving_Bal', 'Total_Trans_Amt', 'Total_Trans_Vol', 'Avg_Utilization_Ratio', 
                 'Use Chip', 'Exp Type', 'Interest_Earned', 'Delinquent_Acc', 
                 'Fraud_Risk_Score', 'Is_Suspicious']
    fact_transactions = df_cc[fact_cols]
    fact_transactions.to_csv('star_schema_output/Fact_Transactions.csv', index=False)

    print("Data processing complete. Star schema exported successfully to 'star_schema_output/'.")

if __name__ == "__main__":
    main()
