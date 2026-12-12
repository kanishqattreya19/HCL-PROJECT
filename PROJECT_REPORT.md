# Project Report: Salary and Hiring Trends by Department

**Author:** Kanishq Attreya  
**Project Type:** End-to-End HR & Workforce Analytics  
**Tools & Technologies:** Python (Pandas, NumPy), MySQL 8.0 (Window Functions & CTEs), Power BI (Power Query M, DAX)

---

## 1. Executive Summary

Organizations frequently struggle to monitor compensation equity, hiring velocity, and departmental turnover when employee records sit across messy exports and disconnected spreadsheets. This project builds an end-to-end HR analytics pipeline—from raw data ingestion and Python cleaning to MySQL analytical querying and Power BI dashboarding—covering **2,500 unique employees** across **8 departments** from **2018 through November 2026**.

Key findings from the analysis:
- **Total Workforce & Attrition:** Of **2,500** total employees, **1,961** are active and **539** have exited, representing a **21.56%** overall attrition rate.
- **Payroll Concentration:** Annual payroll totals **₹229.17 Cr** (`₹2,291,669,500`), with an average salary of **9.17 LPA** (`₹9,16,668`). **Engineering** alone accounts for **32.82%** of total payroll (**₹75.21 Cr**) and **25.00%** of headcount (**625** employees).
- **Pay-to-Experience Alignment:** Compensation correlates strongly with years of experience (**Pearson r = 0.9029**), increasing steadily from **4.31 LPA** (`0–2 yrs`) to **23.38 LPA** (`10+ yrs`).
- **Compensation Dispersion:** **Sales** exhibits the highest internal salary inequality (**CV = 71.67%**, range **₹1.73 LPA – ₹39.35 LPA**), reflecting the spread between entry-level sales reps and VP-level leadership.
- **Attrition Risks:** **Customer Support** (**30.11%**) and **Sales** (**27.51%**) face the highest turnover, whereas **Finance** (**11.16%**) and **IT** (**16.82%**) show the strongest retention.
- **Hiring Trajectory:** Hiring surged **+131.54%** in 2021 (**345** hires) and peaked in **2022** (**452** hires) before moderating to **311–357** hires/year between 2023 and 2025 (**258** YTD through Nov 2026). Seasonally, hiring peaks in **Q1 (Jan–Mar)** and **Q3 (Jul–Sep)**.

---

## 2. Problem Statement & Objectives

HR leadership needs reliable answers to workforce planning and compensation questions that raw HR exports cannot support directly:
1. Eliminate duplicate records, inconsistent department labels, mixed date formats, and corrupted numeric entries from raw employee exports.
2. Store clean, schema-validated employee records in a relational MySQL database (`HR_Analytics`).
3. Analyze departmental headcount, payroll distribution, gender diversity, attrition, and hiring trends over time.
4. Apply SQL window functions (`RANK()`, `DENSE_RANK()`, `ROW_NUMBER()`, `AVG() OVER`) to rank departments, job titles, and top earners.
5. Design an interactive Power BI dashboard powered by reusable DAX measures and Power Query transformations.

---

## 3. System Architecture & Workflow

```text
dataset/raw_hr_data.csv (2,560 messy rows)
        │
        ▼  python/data_cleaning.py (Pandas & NumPy)
dataset/cleaned_hr_data.csv (2,500 clean rows, 23 columns)
        │
        ├──▶ sql/database_creation.sql  ──▶ MySQL HR_Analytics.employees
        │    sql/data_analysis.sql      ──▶ Core KPIs, Trends & Attrition
        │    sql/ranking_queries.sql    ──▶ Window Function Rankings
        │
        └──▶ powerbi/PowerQuery_Transformations.pq + DAX_Measures.dax
             ──▶ 5-Page Power BI Dashboard & HTML Interactive Preview
```

---

## 4. Dataset Overview & Data Dictionary

The raw dataset (`dataset/raw_hr_data.csv`) contains **2,560 rows** and **13 base columns**. After cleaning and feature engineering, `dataset/cleaned_hr_data.csv` contains **2,500 unique employees** and **23 columns**:

| Column | Type | Description |
| :--- | :--- | :--- |
| `Employee_ID` | String (PK) | Unique identifier (`EMP1001` – `EMP3500`) |
| `Employee_Name` | String | Standardized title-case employee name |
| `Gender` | Categorical | `Male`, `Female`, `Non-Binary`, `Not Disclosed` |
| `Age` | Integer | Employee age (`18` – `65` years) |
| `Department` | Categorical | 8 canonical departments (`Engineering`, `Sales`, `Finance`, `IT`, `Marketing`, `Human Resources`, `Operations`, `Customer Support`) |
| `Job_Title` | String | Role title within department (including department interns) |
| `Joining_Date` | Date | Standardized `YYYY-MM-DD` hire date (`2018-01` – `2026-11`) |
| `Exit_Date` | Date (Nullable) | Standardized exit date (`NULL` for `Active` staff) |
| `Employment_Status` | Categorical | `Active` or `Exited` |
| `Salary` | Integer | Annual gross compensation in INR (`₹127,000` – `₹3,935,000`) |
| `Experience_Years` | Float | Total professional experience in years |
| `Location` | Categorical | `Bengaluru`, `Mumbai`, `Hyderabad`, `Pune`, `Delhi NCR`, `Chennai`, `Remote` |
| `Employment_Type` | Categorical | `Full-Time`, `Contract`, `Part-Time`, `Intern` |
| `Is_Salary_Outlier` | Boolean | `True` if salary falls outside 1.5× IQR within department |
| `Salary_LPA` | Float | Annual salary expressed in Lakhs Per Annum (`Salary / 100,000`) |
| `Salary_Band` | Categorical | `0-3 LPA`, `3-6 LPA`, `6-10 LPA`, `10-15 LPA`, `15+ LPA` |
| `Joining_Year` | Integer | Calendar year extracted from `Joining_Date` |
| `Joining_Month` | Integer | Month number (`1` – `12`) |
| `Joining_Month_Name` | String | 3-letter month name (`Jan` – `Dec`) |
| `Joining_Quarter` | String | Quarter label (`Q1` – `Q4`) |
| `Age_Group` | Categorical | `18-25`, `26-35`, `36-45`, `46-65` |
| `Experience_Level` | Categorical | `Entry (0-2 yrs)`, `Mid (2-5 yrs)`, `Senior (5-10 yrs)`, `Lead/Exec (10+ yrs)` |
| `Tenure_Years` | Float | Years between `Joining_Date` and `Exit_Date` (or `2026-12-01` snapshot) |

---

## 5. Data Cleaning & Preprocessing Audit (`python/data_cleaning.py`)

The raw file contained realistic data quality defects across **2,560 rows**:
- **Missing Values:** `Gender` (39), `Age` (30), `Salary` (39), `Experience_Years` (45), `Location` (30), and `Employment_Type` (27).
- **Formatting Inconsistencies:** Mixed date formats (`YYYY-MM-DD`, `DD/MM/YYYY`, `MM-DD-YYYY`, `DD-Mon-YYYY`), formatted salary strings (`"₹1,312,000"`, `471000 INR`, `"N/A"`, `"TBD"`), and unstandardized department aliases (`Engg`, `HR`, `Ops`, `Customer Care`, `Mktg`).

### Cleaning Steps & Verified Audit Results

| Step | Operation | Measured Result |
| :--- | :--- | :--- |
| 1 | Whitespace trimming & deduplication | **60** duplicate records removed (**2,500** unique employees retained) |
| 2 | Categorical normalization | Mapped all aliases into **8** departments, **4** genders, **2** statuses, **4** employment types |
| 3 | Date parsing & logical validation | Parsed mixed formats into `YYYY-MM-DD`; cleared `Exit_Date` for `Active` rows |
| 4 | Invalid numeric detection | Fixed **12** invalid ages (`<18` or `>65`), **7** invalid numeric salaries (`< ₹1L`), **8** negative experience entries |
| 5 | Grouped imputation | Imputed missing `Age`, `Experience_Years`, and `Salary` using `(Department, Job_Title)` medians; modes for `Location` and `Employment_Type` |
| 6 | Outlier detection & winsorization | Capped **12** extreme data-entry spikes (`> ₹60 LPA`) to role/department 95th percentile; flagged **110** genuine IQR outliers in `Is_Salary_Outlier` |
| 7 | Validation assertions | Confirmed unique `Employee_ID`s, non-null salaries `>= ₹100,000`, `Age` in `18–65`, and `Experience_Years >= 0` |

---

## 6. SQL Database & Window Function Analysis (`sql/`)

### 6.1 Database Design (`sql/database_creation.sql`)
Created database `HR_Analytics` with table `employees`, primary key on `Employee_ID`, `CHECK` constraints (`Age BETWEEN 18 AND 65`, `Salary > 0`, `Experience_Years >= 0`), and four indexes (`idx_emp_department`, `idx_emp_joining_date`, `idx_emp_status`, `idx_emp_dept_salary`) to accelerate grouping and partitioned sorting.

### 6.2 Core Analytical Queries (`sql/data_analysis.sql`)
Covers all 10 operational HR questions: total headcount and attrition, department distribution, average/min/max salary and payroll share, yearly and monthly hiring trends (`LAG()` for YoY growth), top-paid job titles, gender breakdown per department, exit counts, and average experience/tenure.

### 6.3 Window Function Rankings (`sql/ranking_queries.sql`)
- **`RANK()`:** Ranks departments by average salary (allowing shared ranks with gaps on ties) and ranks departments by total hiring volume.
- **`DENSE_RANK()`:** Ranks employees within each department (`PARTITION BY Department ORDER BY Salary DESC`) without leaving rank gaps on salary ties, and ranks job titles by mean salary.
- **`ROW_NUMBER()`:** Assigns deterministic sequential positions within each department (tie-breaking on `Experience_Years DESC, Employee_ID ASC`) to isolate the **Top 5 highest-paid employees per department**.
- **`AVG(Salary) OVER (PARTITION BY Department)`:** Computes each department's salary benchmark inline to identify employees earning above their department average.

---

## 7. Power BI Modeling, DAX & Dashboard Design (`powerbi/`)

### 7.1 Data Model & Power Query (`PowerQuery_Transformations.pq`)
- Imports `cleaned_hr_data.csv` with explicit column types and adds `Salary_Band_Order` (`1–5`) and `Experience_Level_Order` (`1–4`) so categorical charts sort logically rather than alphabetically.
- Builds a dedicated `Dim_Calendar` table (`2018-01-01` to `2026-12-31`) linked `1:*` to `employees[Joining_Date]` for time-intelligence calculations.

### 7.2 Reusable DAX Measures (`DAX_Measures.dax`)
Implemented filter-responsive measures including `Total Employees`, `Active Employees`, `Total Exits`, `Attrition Rate`, `Average Salary`, `Average Salary (LPA)`, `Maximum Salary`, `Minimum Salary`, `Department-wise Employee Count`, `Salary Band Distribution %`, `Average Experience`, `Total Hires`, `Year-over-Year Hiring Growth`, `Employees Above Dept Avg`, `Department Salary Rank`, `Department Hiring Rank`, and `Employee Salary Rank in Dept`.

### 7.3 Dashboard Pages (`Dashboard_Build_Guide.md` & `HR_Analytics_Dashboard_Preview.html`)
Organized into five interactive views with synchronized slicers (`Department`, `Gender`, `Job_Title`, `Joining_Year`, `Employment_Status`):
1. **Executive Overview:** 6 top KPI cards, departmental average salary bar chart, and department workforce/attrition summary table.
2. **Salary Analysis:** Salary band distribution (`0-3 LPA` to `15+ LPA`), min-vs-max spread table, and Top 10 highest-paid employees.
3. **Hiring Trends:** Yearly hiring volume with YoY % change, monthly hiring seasonality, and department hiring vs. active retention.
4. **Workforce Analysis:** Gender and employment-type donut charts, experience-level pay progression, and department attrition ranking.
5. **Ranking Analysis:** Department salary vs. hiring rank table, Top 10 job titles by average salary, and Top 5 highest-paid employees per department.

---

## 8. Detailed Analytical Findings

### 8.1 Department Performance Summary

| Salary Rank | Hiring Rank | Department | Headcount | Share | Avg Salary (INR) | Avg LPA | Min – Max (LPA) | Total Payroll (INR) | Payroll Share | Attrition % | Avg Exp |
| :---: | :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | 1 | **Engineering** | 625 | 25.00% | ₹1,203,369 | 12.03 | 1.80 – 39.18 | ₹75,21,05,500 | 32.82% | 21.44% | 4.19 yrs |
| 2 | 2 | **Sales** | 429 | 17.16% | ₹1,008,966 | 10.09 | 1.73 – 39.35 | ₹43,28,46,500 | 18.89% | 27.51% | 4.88 yrs |
| 3 | 6 | **Finance** | 215 | 8.60% | ₹962,791 | 9.63 | 1.80 – 30.90 | ₹20,70,00,000 | 9.03% | 11.16% | 4.57 yrs |
| 4 | 3 | **IT** | 321 | 12.84% | ₹821,598 | 8.22 | 1.80 – 25.68 | ₹26,37,33,000 | 11.51% | 16.82% | 4.13 yrs |
| 5 | 7 | **Marketing** | 179 | 7.16% | ₹821,480 | 8.21 | 1.80 – 31.86 | ₹14,70,45,000 | 6.42% | 23.46% | 3.85 yrs |
| 6 | 8 | **Human Resources** | 152 | 6.08% | ₹743,138 | 7.43 | 1.80 – 26.23 | ₹11,29,57,000 | 4.93% | 19.08% | 4.24 yrs |
| 7 | 4 | **Operations** | 310 | 12.40% | ₹741,476 | 7.41 | 1.74 – 31.21 | ₹22,98,57,500 | 10.03% | 18.39% | 3.99 yrs |
| 8 | 5 | **Customer Support** | 269 | 10.76% | ₹543,216 | 5.43 | 1.27 – 17.75 | ₹14,61,25,000 | 6.38% | 30.11% | 3.34 yrs |

### 8.2 Salary Band & Experience Progression
- **Salary Bands:** `6-10 LPA` (**757** employees, **30.28%**) and `3-6 LPA` (**729**, **29.16%**) make up nearly **60%** of the workforce, followed by `10-15 LPA` (**422**, **16.88%**), `15+ LPA` (**385**, **15.40%**), and `0-3 LPA` (**207**, **8.28%**).
- **Experience Progression:** Average pay increases sharply with experience (`r = 0.9029`):
  - `Entry (0-2 yrs)`: **844** employees — **4.31 LPA** avg
  - `Mid (2-5 yrs)`: **871** employees — **7.92 LPA** avg
  - `Senior (5-10 yrs)`: **606** employees — **13.52 LPA** avg
  - `Lead/Exec (10+ yrs)`: **179** employees — **23.38 LPA** avg

### 8.3 Salary Inequality & Top Compensation
- **Pay Dispersion:** **Sales** shows the largest standard deviation (**₹7,23,155**) and highest Coefficient of Variation (**71.67%**), followed by **Operations** (**CV = 65.95%**) and **Human Resources** (**CV = 62.01%**). **IT** (**CV = 57.26%**) and **Customer Support** (**CV = 58.22%**) are the most tightly banded.
- **Above-Department-Average Earners:** Across departments, **36.13% to 40.00%** of staff earn above their department mean (led by Finance and Engineering at **40.00%**), confirming a right-skewed salary structure where senior leadership pulls department means above the median.
- **Top 5 Job Titles (by Avg Salary):**
  1. `VP of Sales` (Sales, 17 staff) — **29.97 LPA** (max 39.35 LPA)
  2. `Financial Controller` (Finance, 6 staff) — **28.26 LPA**
  3. `Engineering Manager` (Engineering, 24 staff) — **27.60 LPA** (max 39.18 LPA)
  4. `Head of Marketing` (Marketing, 5 staff) — **24.52 LPA**
  5. `Director of Operations` (Operations, 12 staff) — **23.91 LPA**

### 8.4 Workforce Composition & Hiring Trends
- **Gender & Employment Type:** Workforce is **55.28%** Male (`1,382`), **40.32%** Female (`1,008`), **2.88%** Non-Binary (`72`), and **1.52%** Not Disclosed (`38`). By contract type, **82.48%** are Full-Time (`2,062`), **8.40%** Contract (`210`), **5.12%** Part-Time (`128`), and **4.00%** Intern (`100`).
- **Annual Hiring Trend:** 2018 (**124**) → 2019 (**158**, `+27.42%`) → 2020 (**149**, `-5.70%`) → 2021 (**345**, `+131.54%`) → 2022 (**452**, `+31.01%`, peak) → 2023 (**357**, `-21.02%`) → 2024 (**346**, `-3.08%`) → 2025 (**311**, `-10.12%`) → 2026 Jan–Nov (**258**, `-17.04%`).
- **Monthly Seasonality:** Hiring peaks in **January (265, 10.60%)**, **August (244, 9.76%)**, **March (242, 9.68%)**, **July (238, 9.52%)**, and **September (227, 9.08%)**, and slows sharply in **December (116, 4.64%)**.

---

## 9. Business Recommendations

1. **Target Retention Programs in Customer Support & Sales:** With attrition at **30.11%** and **27.51%** respectively, HR should conduct exit-interview root-cause reviews, clarify career-progression milestones from `Support Associate` / `SDR` to senior bands, and benchmark early-tenure compensation (`0–2 yrs`).
2. **Review Variable Pay Structure in Sales:** Because Sales carries the widest pay dispersion (**CV = 71.67%**), separating fixed base pay from performance incentives in future reporting will help leadership distinguish high performers from structural underpayment at entry levels.
3. **Align Recruiting Capacity with Q1/Q3 Peaks:** Nearly **57%** of annual hiring occurs in Q1 (Jan–Mar) and Q3 (Jul–Sep). Talent acquisition teams can schedule campus/lateral drives ahead of December and June to prevent onboarding bottlenecks.
4. **Optimize Engineering & IT Workforce Mix:** Engineering alone consumes **32.82%** of total payroll. Balancing senior hiring (`Tech Lead` / `Engineering Manager`) with structured mid-level mentorship can manage payroll growth while sustaining delivery capacity.

---

## 10. Limitations & Future Scope

- **Simulated Dataset:** The dataset simulates a realistic corporate HR export rather than live production HRIS records; salary bands reflect Indian corporate compensation (`LPA`).
- **Missing Performance & Exit-Reason Fields:** Adding performance ratings, base-vs-bonus split, and structured exit reasons (voluntary vs. involuntary) would allow deeper pay-for-performance and regrettable-attrition modeling.
- **Native `.pbix` Packaging:** Power Query M, DAX measures, and build notes are provided in `powerbi/`; opening Power BI Desktop on Windows to save the final `.pbix` binary will enable scheduled refreshes against a live MySQL server.
