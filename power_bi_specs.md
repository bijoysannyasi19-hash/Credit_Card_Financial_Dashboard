# Power BI Data Modeling & DAX Measures Library

## TASK 3: POWER QUERY M-CODE & DATA MODELING

### 1. Dynamic `Dim_Date` Table (Advanced Editor M-Code)
To ensure robust Time Intelligence in Power BI, use this dynamic calendar table script. It automatically adjusts based on the min and max dates in `Fact_Transactions`.

```powerquery
let
    // 1. Fetch Min and Max dates dynamically from Fact_Transactions
    StartDate = List.Min(Fact_Transactions[Week_Start_Date]),
    EndDate = List.Max(Fact_Transactions[Week_Start_Date]),
    
    // 2. Calculate duration
    Duration = Duration.Days(EndDate - StartDate) + 1,
    
    // 3. Generate list of dates
    Dates = List.Dates(StartDate, Duration, #duration(1, 0, 0, 0)),
    
    // 4. Convert to Table
    #"Converted to Table" = Table.FromList(Dates, Splitter.SplitByNothing(), null, null, ExtraValues.Error),
    #"Renamed Columns" = Table.RenameColumns(#"Converted to Table",{{"Column1", "Date"}}),
    #"Changed Type" = Table.TransformColumnTypes(#"Renamed Columns",{{"Date", type date}}),
    
    // 5. Add custom date hierarchies
    #"Inserted Year" = Table.AddColumn(#"Changed Type", "Year", each Date.Year([Date]), Int64.Type),
    #"Inserted Quarter" = Table.AddColumn(#"Inserted Year", "Quarter", each "Q" & Text.From(Date.QuarterOfYear([Date])), type text),
    #"Inserted Month" = Table.AddColumn(#"Inserted Quarter", "Month Number", each Date.Month([Date]), Int64.Type),
    #"Inserted Month Name" = Table.AddColumn(#"Inserted Month", "Month Name", each Date.MonthName([Date]), type text),
    #"Inserted Short Month" = Table.AddColumn(#"Inserted Month Name", "Short Month", each Text.Start([Month Name], 3), type text),
    #"Inserted Week of Year" = Table.AddColumn(#"Inserted Short Month", "Week of Year", each Date.WeekOfYear([Date]), Int64.Type),
    #"Inserted Day of Week" = Table.AddColumn(#"Inserted Week of Year", "Day of Week", each Date.DayOfWeekName([Date]), type text),
    #"Inserted Is Weekend" = Table.AddColumn(#"Inserted Day of Week", "Is Weekend", each if Date.DayOfWeek([Date]) >= 5 then 1 else 0, Int64.Type)
in
    #"Inserted Is Weekend"
```

### 2. Data Modeling & Relationship Optimization
Create a standard Star Schema to ensure peak DAX performance.

**Fact Table:** `Fact_Transactions`
**Dimension Tables:** `Dim_Customer`, `Dim_Card`, `Dim_Geography`, `Dim_Date`

**Relationships:**
1. `Dim_Customer[Client_Num]` (1) ➔ `Fact_Transactions[Client_Num]` (*)  | Cross-Filter: **Single**
2. `Dim_Card[Client_Num]` (1) ➔ `Fact_Transactions[Client_Num]` (*)      | Cross-Filter: **Single**
3. `Dim_Geography[Client_Num]` (1) ➔ `Fact_Transactions[Client_Num]` (*) | Cross-Filter: **Single**
4. `Dim_Date[Date]` (1) ➔ `Fact_Transactions[Week_Start_Date]` (*)       | Cross-Filter: **Single**

**Optimization Tips:**
- **Hide Keys:** Hide `Client_Num` and `Transaction_ID` in `Fact_Transactions` to force users to filter via Dimension tables.
- **Data Types:** Ensure `Total_Trans_Amt` is formatted as Fixed Decimal Number (Currency) to prevent floating-point rounding errors.
- **Sort By Column:** Sort `Month Name` by `Month Number`.

---

## TASK 4: COMPLETE DAX MEASURES LIBRARY

### 1. Base Measures
```dax
Total Revenue = SUM(Fact_Transactions[Total_Trans_Amt]) + SUM(Fact_Transactions[Interest_Earned])
// Explanation: Combines transaction amount and interest for a holistic revenue metric.

Total Interest = SUM(Fact_Transactions[Interest_Earned])
Total Income = SUM(Dim_Customer[Income])
Total Transactions = COUNTROWS(Fact_Transactions)
Customer Count = DISTINCTCOUNT(Fact_Transactions[Client_Num])
```

### 2. Averages
```dax
Average Transaction = 
VAR _total_revenue = [Total Revenue]
VAR _total_txns = [Total Transactions]
RETURN DIVIDE(_total_revenue, _total_txns, 0)
// Explanation: Protects against divide-by-zero errors.

Average Revenue per User (ARPU) = 
DIVIDE([Total Revenue], [Customer Count], 0)
```

### 3. Customer Analytics
```dax
Active Customers = 
CALCULATE(
    [Customer Count],
    Fact_Transactions[Total_Trans_Amt] > 0
)

Customer Lifetime Value (CLV) Proxy = 
VAR _avg_spend = [Average Revenue per User (ARPU)]
VAR _avg_lifespan_months = 36 // Assumed 3 year average retention
RETURN _avg_spend * _avg_lifespan_months

New Customers = 
CALCULATE(
    [Customer Count],
    FILTER(
        Dim_Customer,
        [Total Transactions] > 0 && 
        CALCULATE([Total Transactions], DATEADD(Dim_Date[Date], -1, MONTH)) = 0
    )
)

Returning Customers = 
CALCULATE(
    [Customer Count],
    FILTER(
        Dim_Customer,
        [Total Transactions] > 0 && 
        CALCULATE([Total Transactions], DATEADD(Dim_Date[Date], -1, MONTH)) > 0
    )
)

Retention Rate = 
VAR _current_customers = [Customer Count]
VAR _past_customers = CALCULATE([Customer Count], DATEADD(Dim_Date[Date], -1, MONTH))
RETURN DIVIDE(_current_customers, _past_customers, 0)
```

### 4. Time Intelligence
```dax
Revenue YTD = TOTALYTD([Total Revenue], Dim_Date[Date])
Revenue QTD = TOTALQTD([Total Revenue], Dim_Date[Date])
Revenue MTD = TOTALMTD([Total Revenue], Dim_Date[Date])

Previous Month Revenue = 
CALCULATE(
    [Total Revenue],
    PREVIOUSMONTH(Dim_Date[Date])
)

Previous Year Revenue = 
CALCULATE(
    [Total Revenue],
    SAMEPERIODLASTYEAR(Dim_Date[Date])
)

Rolling 12 Months Revenue = 
CALCULATE(
    [Total Revenue],
    DATESINPERIOD(Dim_Date[Date], MAX(Dim_Date[Date]), -12, MONTH)
)

Monthly Growth % = 
VAR _current = [Total Revenue]
VAR _prev = [Previous Month Revenue]
RETURN DIVIDE(_current - _prev, _prev, 0)

Quarterly Growth % = 
VAR _current = [Total Revenue]
VAR _prev = CALCULATE([Total Revenue], PREVIOUSQUARTER(Dim_Date[Date]))
RETURN DIVIDE(_current - _prev, _prev, 0)

Yearly Growth % = 
VAR _current = [Total Revenue]
VAR _prev = [Previous Year Revenue]
RETURN DIVIDE(_current - _prev, _prev, 0)
```

### 5. Advanced Analytics
```dax
Revenue Contribution % = 
VAR _current_segment = [Total Revenue]
VAR _all_segments = CALCULATE([Total Revenue], ALL(Dim_Customer))
RETURN DIVIDE(_current_segment, _all_segments, 0)
// Explanation: Dynamically calculates the % of revenue a specific slice (e.g., state or segment) contributes to the whole.

Running Total Revenue = 
CALCULATE(
    [Total Revenue],
    FILTER(
        ALL(Dim_Date),
        Dim_Date[Date] <= MAX(Dim_Date[Date])
    )
)

Profit Margin (Proxy) = 
VAR _revenue = [Total Revenue]
VAR _acquisition_cost = SUM(Fact_Transactions[Customer_Acq_Cost]) // Assuming joined or calculated
RETURN DIVIDE(_revenue - _acquisition_cost, _revenue, 0)
```

### 6. Dynamic Features
```dax
Dynamic Ranking (Top N States) = 
RANKX(
    ALLSELECTED(Dim_Geography[state_cd]),
    [Total Revenue],
    ,
    DESC,
    Dense
)
// Explanation: Allows dynamic ranking of states based on filtered contexts.

// To implement Dynamic KPI Selection, you would create a disconnected 'Metric Selection' table.
Dynamic KPI Value = 
VAR _selectedMetric = SELECTEDVALUE('Metric Selection'[MetricName], "Revenue")
RETURN 
SWITCH(
    TRUE(),
    _selectedMetric = "Revenue", [Total Revenue],
    _selectedMetric = "Transactions", [Total Transactions],
    _selectedMetric = "Customers", [Customer Count],
    [Total Revenue]
)

Variance Analysis (Actual vs Target) = 
VAR _actual = [Total Revenue]
VAR _target = [Total Revenue] * 1.05 // Assuming a flat 5% growth target for demonstration
VAR _variance = _actual - _target
VAR _variance_pct = DIVIDE(_variance, _target, 0)
RETURN _variance_pct
// Explanation: Calculates the variance percentage against a predefined or dynamic target.
```
