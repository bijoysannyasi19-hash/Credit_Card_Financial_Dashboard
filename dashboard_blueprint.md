# Dashboard UI/UX & Architecture Blueprint

## Global Aesthetics & Theme: "Midnight FinTech" (Requested Color Change)
To make this portfolio piece stand out, we are implementing a **Premium Dark Mode** theme. This provides a sleek, modern FinTech aesthetic that reduces eye strain and makes bright data points pop, highlighting your design capabilities to recruiters.

**Color Palette (HEX Codes):**
- **Background:** `#0F172A` (Deep Slate Blue)
- **Card/Container Backgrounds:** `#1E293B` (Soft Dark Blue, with `5px` corner radius and a subtle drop shadow `#000000 20% opacity`)
- **Primary Accent (Revenue/Positive):** `#10B981` (Vibrant Emerald)
- **Secondary Accent (Transactions):** `#3B82F6` (Electric Blue)
- **Warning/Fraud Accent:** `#EF4444` (Bright Crimson)
- **Text (Primary):** `#F8FAFC` (Off-White for titles and KPIs)
- **Text (Secondary):** `#94A3B8` (Cool Grey for axes and labels)

**Layout Principle:** 
Follow the 'F-Pattern' for reading. Title and dynamic filters on the top bar. High-level KPIs directly below. Charts split into a 2-column or 3-column grid below the KPIs.

---

## 1. Executive Dashboard (The "Hook")
**Purpose:** High-level overview for C-Suite executives.
- **Top Bar:** Title, Dynamic Date Slicer, State Slicer.
- **KPI Cards (Top Row):** Total Revenue (Emerald), Total Transactions (Blue), Total Interest, Active Customers, Overall Profit Margin. 
  - *UX Feature:* Each KPI has a subtle sparkline chart in the background showing 12-month rolling trends.
- **Main Visuals:**
  - **Left Area:** Area Chart of `Revenue YTD` vs `Previous Year Revenue` (Emerald filled area vs Dotted grey line).
  - **Center:** Filled Map showing Revenue by State.
  - **Right Area:** Donut Chart of Revenue by Card Category.
- **Interactivity:** 
  - *Cross-Filtering:* Clicking a state on the map filters the area chart and KPI cards.
  - *Drill Through:* Right-click a state to drill through to the Customer Dashboard.

## 2. Customer Dashboard (Demographics & Segments)
**Purpose:** Understand *who* is driving the revenue.
- **KPI Cards:** Customer Count, ARPU, Customer Lifetime Value (CLV), Retention Rate.
- **Main Visuals:**
  - **Top Left:** Matrix or Tree Map of RFM Segmentation (Champions, Loyalists, etc.).
  - **Top Right:** Bar Chart of Revenue by Education Level & Income Cohort.
  - **Bottom Left:** Clustered Column Chart comparing Male vs Female spending across Job types.
  - **Bottom Right:** Scatter Plot (Age vs. Total Spend) with a trend line.
- **Interactivity:**
  - *Tooltips:* Hovering over an RFM segment reveals a custom tooltip page showing the top 3 job categories for that segment.

## 3. Transaction Dashboard (Behavioral Analysis)
**Purpose:** Analyze *how* and *where* money is being spent.
- **KPI Cards:** Average Transaction Value, Total Revolving Balance, Total Debt, Avg Utilization Ratio.
- **Main Visuals:**
  - **Left Area (Bar Chart):** Revenue by Expenditure Type (Bills, Entertainment, Fuel, Grocery, Travel).
  - **Top Right (Line Chart):** Weekly Transaction Volume to identify seasonal peaks.
  - **Bottom Right (Pie Chart):** Transaction count by 'Use Chip' vs 'Swipe' vs 'Online'.
- **Interactivity:**
  - *Bookmarks:* A toggle button at the top to switch the Bar Chart view between `Total Revenue` and `Total Transactions`.

## 4. Fraud Analytics Dashboard
**Purpose:** Risk mitigation and identifying anomalies (Utilizing the Python Machine Learning outputs).
- **KPI Cards (Crimson Red Accents):** Suspicious Transactions Count, Total Amount at Risk, Average Fraud Risk Score.
- **Main Visuals:**
  - **Center Area (Heatmap/Matrix):** State vs Expenditure Type, with color saturation based on `Avg Fraud Risk Score`.
  - **Left Area (Table):** Detailed list of top 50 highly suspicious transactions (`Is_Suspicious = 1`), showing Client_Num, Amount, and Risk Score.
  - **Right Area (Gauge Chart):** Current overall Risk Index compared to a safe threshold (e.g., 5%).
- **Interactivity:**
  - *What-If Parameter:* A slider to adjust the "Risk Tolerance Threshold" (e.g., Only show transactions with a Risk Score > 85).

## 5. Forecast Dashboard
**Purpose:** Predictive analytics for future strategy.
- **KPI Cards:** Projected 3-Month Revenue, Projected 6-Month Volume.
- **Main Visuals:**
  - **Center Large Visual:** A native Power BI Line Chart equipped with the built-in "Forecast" analytical feature, showing historical Monthly Revenue and predicting the next 6 months with a 95% Confidence Interval (Grey shaded area).
  - **Bottom Visual:** Waterfall Chart showing expected additions and deductions to next quarter's revenue based on current trends.

---

## Technical Navigation Architecture
- **Navigation Buttons:** A persistent left-hand or top-hand navigation pane on every page with subtle, glowing hover effects.
- **Bookmarks:** Used extensively on the Transaction page to swap visual types without cluttering the screen.
- **Drill-Through:** Set up from the Executive Map to dive into specific States on the Customer page.
- **Custom Tooltips:** Build a separate, hidden 320x240 pixel page to serve as a custom tooltip for the RFM Segment visual, providing deeper context without clicking.
