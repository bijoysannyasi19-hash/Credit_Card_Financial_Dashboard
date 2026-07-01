# Credit Card Financial Analytics & Risk Dashboard

![Dashboard Preview](https://img.shields.io/badge/PowerBI-Dashboard-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![Python](https://img.shields.io/badge/Python-ETL_&_ML-3776AB?style=for-the-badge&logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Database-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)

## Project Overview
The **Credit Card Financial Analytics & Risk Dashboard** is an enterprise-grade, end-to-end Business Intelligence solution designed to provide C-Suite executives with real-time visibility into customer spending behavior, revenue optimization, and fraud risk mitigation. 

By integrating an automated Python ETL pipeline, Machine Learning (Isolation Forest) for anomaly detection, a highly optimized PostgreSQL Star Schema, and a dynamic Power BI interface, this project translates 10,000+ rows of raw transactional data into actionable strategic insights.

## Business Problem
Financial institutions face massive data fragmentation, making it difficult to holistically assess customer lifetime value (CLV), accurately identify at-risk accounts, and dynamically track revenue by card category. Furthermore, rudimentary rule-based fraud detection yields too many false positives. This project solves these issues by creating a centralized, analytically rigorous data model and reporting suite.

## Objectives
- **Data Architecture:** Build a robust, scalable Star Schema for fast querying.
- **Customer Segmentation:** Implement RFM (Recency, Frequency, Monetary) analysis to segment the customer base dynamically.
- **Risk Mitigation:** Deploy unsupervised machine learning to assign a 'Fraud Risk Score' to every transaction.
- **Interactive BI:** Design a "Midnight FinTech" dark-themed Power BI dashboard with drill-through capabilities, dynamic KPIs, and what-if parameters.
- **Strategic Impact:** Deliver data-backed recommendations to improve profit margins and reduce customer churn.

## The Dataset
The project utilizes comprehensive financial datasets:
- **`credit_card.csv`**: Contains transactional data including utilization ratios, revolving balances, transaction volumes, and categorical expenditure types.
- **`customer.csv`**: Contains demographic data including age, income, education, and marital status.

## Data Architecture (Star Schema)
The data is modeled in a highly optimized Star Schema:
- **Fact Table:** `Fact_Transactions` (Contains transactional metrics and Fraud Risk Scores)
- **Dimensions:** 
  - `Dim_Customer` (Includes RFM Segmentation)
  - `Dim_Card` (Card categories, limits, fees)
  - `Dim_Geography` (State, Zipcode)
  - `Dim_Date` (Dynamic M-Code generated calendar table)

## Technologies Used
- **Data Engineering / ML:** Python (Pandas, Scikit-Learn, NumPy)
- **Database / Storage:** PostgreSQL, Advanced SQL (CTEs, Window Functions)
- **Business Intelligence:** Power BI (DAX, Power Query M-Code, Custom Visuals)
- **Design / UI:** Figma (Mockups), Native Power BI theming (JSON)

## Folder Structure
```text
├── data_preprocessing.py        # Python ETL & ML Script
├── analytics_and_schema.sql     # PostgreSQL DDL & Advanced Queries
├── power_bi_specs.md            # DAX Measures & M-Code Documentation
├── dashboard_blueprint.md       # UI/UX Specifications
├── business_insights.md         # 25 Insights & 20 Exec Recommendations
├── README.md                    # Project Documentation
└── star_schema_output/          # Processed CSVs ready for Power BI Import
```

## Future Improvements
- **Real-Time Streaming:** Implement Apache Kafka and Power BI DirectQuery for live transaction monitoring.
- **Predictive Churn Modeling:** Upgrade the RFM segmentation with an XGBoost classifier to predict exact churn probability.
- **Automated Deployment:** Containerize the Python pipeline using Docker and orchestrate with Apache Airflow.


