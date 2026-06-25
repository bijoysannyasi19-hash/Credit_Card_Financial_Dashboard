-- ==============================================================================
-- CREDIT CARD FINANCIAL ANALYTICS - ENTERPRISE SCHEMA & ADVANCED QUERIES
-- Target DB: PostgreSQL / SQL Server
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. DDL: STAR SCHEMA CREATION
-- ------------------------------------------------------------------------------

-- DROP TABLES IF THEY EXIST TO ENSURE CLEAN BUILD
DROP TABLE IF EXISTS Fact_Transactions;
DROP TABLE IF EXISTS Dim_Card;
DROP TABLE IF EXISTS Dim_Geography;
DROP TABLE IF EXISTS Dim_Customer;

-- CREATE DIMENSION: Dim_Customer
CREATE TABLE Dim_Customer (
    Client_Num VARCHAR(50) PRIMARY KEY,
    Customer_Age INT,
    Gender VARCHAR(5),
    Dependent_Count INT,
    Education_Level VARCHAR(50),
    Marital_Status VARCHAR(50),
    Customer_Job VARCHAR(50),
    Income INT,
    Cust_Satisfaction_Score INT,
    Customer_Segment VARCHAR(50),
    Recency INT,
    Frequency INT,
    Monetary NUMERIC(15,2)
);

-- CREATE DIMENSION: Dim_Geography
CREATE TABLE Dim_Geography (
    Location_ID SERIAL PRIMARY KEY,
    Client_Num VARCHAR(50),
    state_cd VARCHAR(5),
    Zipcode VARCHAR(20),
    FOREIGN KEY (Client_Num) REFERENCES Dim_Customer(Client_Num)
);

-- CREATE DIMENSION: Dim_Card
CREATE TABLE Dim_Card (
    Card_ID SERIAL PRIMARY KEY,
    Client_Num VARCHAR(50),
    Card_Category VARCHAR(50),
    Credit_Limit NUMERIC(15,2),
    Annual_Fees NUMERIC(10,2),
    FOREIGN KEY (Client_Num) REFERENCES Dim_Customer(Client_Num)
);

-- CREATE FACT TABLE: Fact_Transactions
CREATE TABLE Fact_Transactions (
    Transaction_ID VARCHAR(50) PRIMARY KEY,
    Client_Num VARCHAR(50),
    Week_Start_Date DATE,
    Qtr VARCHAR(5),
    current_year INT,
    Total_Revolving_Bal NUMERIC(15,2),
    Total_Trans_Amt NUMERIC(15,2),
    Total_Trans_Vol INT,
    Avg_Utilization_Ratio NUMERIC(5,3),
    Use_Chip VARCHAR(20),
    Exp_Type VARCHAR(50),
    Interest_Earned NUMERIC(15,2),
    Delinquent_Acc INT,
    Fraud_Risk_Score NUMERIC(5,2),
    Is_Suspicious INT,
    FOREIGN KEY (Client_Num) REFERENCES Dim_Customer(Client_Num)
);

-- CREATE INDEXES FOR PERFORMANCE OPTIMIZATION
CREATE INDEX idx_fact_date ON Fact_Transactions(Week_Start_Date);
CREATE INDEX idx_fact_client ON Fact_Transactions(Client_Num);
CREATE INDEX idx_cust_segment ON Dim_Customer(Customer_Segment);


-- ------------------------------------------------------------------------------
-- 2. ADVANCED SQL QUERIES & ANALYTICS
-- ------------------------------------------------------------------------------

-- =========================================================
-- A. Customer Analysis (Demographics, Top/Bottom Customers)
-- =========================================================

-- 1. Top 5 Most Valuable Customers by Lifetime Monetary Value (with Segmentation)
-- Uses SUM window function or direct aggregation. We join Fact and Dim tables.
SELECT 
    c.Client_Num,
    c.Customer_Segment,
    c.Customer_Job,
    SUM(f.Total_Trans_Amt) as Total_Revenue,
    RANK() OVER(ORDER BY SUM(f.Total_Trans_Amt) DESC) as Customer_Rank
FROM 
    Dim_Customer c
JOIN 
    Fact_Transactions f ON c.Client_Num = f.Client_Num
GROUP BY 
    c.Client_Num, c.Customer_Segment, c.Customer_Job
ORDER BY 
    Total_Revenue DESC
LIMIT 5;

-- 2. Average Transaction Value by Education and Income Cohort
-- Groups customers to find demographics with the highest spending power.
SELECT 
    c.Education_Level,
    CASE 
        WHEN c.Income < 30000 THEN 'Low Income'
        WHEN c.Income BETWEEN 30000 AND 80000 THEN 'Middle Income'
        ELSE 'High Income'
    END AS Income_Cohort,
    ROUND(AVG(f.Total_Trans_Amt / NULLIF(f.Total_Trans_Vol, 0)), 2) as Avg_Transaction_Value,
    COUNT(DISTINCT c.Client_Num) as Customer_Count
FROM 
    Dim_Customer c
JOIN 
    Fact_Transactions f ON c.Client_Num = f.Client_Num
GROUP BY 
    1, 2
ORDER BY 
    Avg_Transaction_Value DESC;

-- =========================================================
-- B. Revenue Analysis (Monthly, State-wise, Growth)
-- =========================================================

-- 3. Monthly Revenue Growth Analysis (MoM %) using CTEs and Window Functions
-- Demonstrates advanced SQL capability: LAG() to find previous month's revenue.
WITH MonthlyRevenue AS (
    SELECT 
        DATE_TRUNC('month', Week_Start_Date) as Revenue_Month,
        SUM(Total_Trans_Amt + Interest_Earned) as Total_Revenue
    FROM 
        Fact_Transactions
    GROUP BY 
        1
)
SELECT 
    Revenue_Month,
    Total_Revenue,
    LAG(Total_Revenue) OVER(ORDER BY Revenue_Month) as Prev_Month_Revenue,
    ROUND(
        ((Total_Revenue - LAG(Total_Revenue) OVER(ORDER BY Revenue_Month)) / 
        NULLIF(LAG(Total_Revenue) OVER(ORDER BY Revenue_Month), 0)) * 100, 
    2) as MoM_Growth_Percentage
FROM 
    MonthlyRevenue
ORDER BY 
    Revenue_Month;

-- 4. Most Profitable States & Penetration Rate
-- Joins Geography, Customers, and Transactions to evaluate state-level performance.
SELECT 
    g.state_cd,
    SUM(f.Total_Trans_Amt + f.Interest_Earned) as Total_Revenue,
    COUNT(DISTINCT c.Client_Num) as Unique_Customers,
    ROUND(SUM(f.Total_Trans_Amt + f.Interest_Earned) / COUNT(DISTINCT c.Client_Num), 2) as Revenue_Per_User
FROM 
    Dim_Geography g
JOIN 
    Dim_Customer c ON g.Client_Num = c.Client_Num
JOIN 
    Fact_Transactions f ON c.Client_Num = f.Client_Num
GROUP BY 
    g.state_cd
ORDER BY 
    Total_Revenue DESC
LIMIT 10;

-- =========================================================
-- C. Card & Transaction Analysis (Fraud, Categories)
-- =========================================================

-- 5. Suspicious Transaction Pattern Analysis (Fraud Detection Metrics)
-- Identifies Merchant Categories (Exp_Type) with the highest rate of suspicious transactions.
SELECT 
    f.Exp_Type as Merchant_Category,
    COUNT(f.Transaction_ID) as Total_Transactions,
    SUM(f.Is_Suspicious) as Fraud_Flags,
    ROUND((SUM(f.Is_Suspicious)::NUMERIC / COUNT(f.Transaction_ID)) * 100, 2) as Fraud_Rate_Percentage,
    ROUND(AVG(f.Fraud_Risk_Score), 2) as Avg_Risk_Score
FROM 
    Fact_Transactions f
GROUP BY 
    f.Exp_Type
HAVING 
    COUNT(f.Transaction_ID) > 50 -- Ensure statistical significance
ORDER BY 
    Fraud_Rate_Percentage DESC;

-- 6. Credit Utilization vs Delinquency by Card Category
-- Analyzes risk parameters based on the type of card held by the user.
SELECT 
    cd.Card_Category,
    ROUND(AVG(f.Avg_Utilization_Ratio), 4) as Average_Utilization,
    SUM(f.Delinquent_Acc) as Total_Delinquent_Accounts,
    SUM(f.Total_Revolving_Bal) as Total_Debt_Revolving
FROM 
    Dim_Card cd
JOIN 
    Fact_Transactions f ON cd.Client_Num = f.Client_Num
GROUP BY 
    cd.Card_Category
ORDER BY 
    Total_Delinquent_Accounts DESC;

-- 7. Payment Methods Breakdown (Swipe vs Chip vs Online)
-- Analyzes transaction volume and fraud rates across different payment methods.
SELECT 
    f.Use_Chip AS Payment_Method,
    COUNT(f.Transaction_ID) AS Total_Transactions,
    SUM(f.Total_Trans_Amt) AS Total_Revenue,
    ROUND(AVG(f.Total_Trans_Amt), 2) AS Avg_Transaction_Value,
    SUM(f.Is_Suspicious) AS Suspicious_Flags,
    ROUND((SUM(f.Is_Suspicious)::NUMERIC / COUNT(f.Transaction_ID)) * 100, 2) AS Fraud_Rate_Pct
FROM 
    Fact_Transactions f
GROUP BY 
    f.Use_Chip
ORDER BY 
    Total_Transactions DESC;

-- 8. Customer Retention Analysis
-- Identifies returning vs lost customers by comparing current month transactions to previous months.
WITH MonthlyActiveUsers AS (
    SELECT 
        Client_Num,
        DATE_TRUNC('month', Week_Start_Date) AS Activity_Month
    FROM 
        Fact_Transactions
    GROUP BY 
        1, 2
)
SELECT 
    m1.Activity_Month AS Current_Month,
    COUNT(DISTINCT m1.Client_Num) AS Active_Customers,
    COUNT(DISTINCT m2.Client_Num) AS Retained_Customers,
    ROUND(
        (COUNT(DISTINCT m2.Client_Num)::NUMERIC / NULLIF(COUNT(DISTINCT m1.Client_Num), 0)) * 100, 
    2) AS Retention_Rate_Pct
FROM 
    MonthlyActiveUsers m1
LEFT JOIN 
    MonthlyActiveUsers m2 
    ON m1.Client_Num = m2.Client_Num 
    AND m1.Activity_Month = m2.Activity_Month + INTERVAL '1 month'
GROUP BY 
    m1.Activity_Month
ORDER BY 
    m1.Activity_Month;
