# Salary and Hiring Trends by Department

An end-to-end HR analytics project built with **Python**, **MySQL**, and **Power BI** to explore employee compensation, hiring seasonality, workforce composition, and departmental attrition across a 2,500-employee organization.

## Overview

Raw HR exports rarely arrive clean—they come with duplicate employee rows, mixed date formats, currency strings, and typos in department names. This project walks through the full analytics workflow:

1. **Data Cleaning & Feature Engineering (`python/data_cleaning.py`)** — Cleans 2,560 raw records into 2,500 validated employee profiles using Pandas and NumPy, handles missing/invalid entries, caps extreme salary spikes, flags IQR outliers, and derives LPA salary bands, tenure, and joining cohorts.
2. **MySQL Storage & Analysis (`sql/`)** — Defines the `HR_Analytics` schema, loads the cleaned CSV, answers core workforce and payroll questions, and uses window functions (`RANK()`, `DENSE_RANK()`, `ROW_NUMBER()`, `LAG()`, `AVG() OVER`) for departmental rankings.
3. **Power BI Reporting (`powerbi/`)** — Provides Power Query M transformations, filter-responsive DAX measures, layout notes, and a lightweight browser preview (`HR_Analytics_Dashboard_Preview.html`).

## Project Files

```text
HR-Analytics/
├── dataset/
│   ├── raw_hr_data.csv                     # Raw HR export (2,560 rows)
│   └── cleaned_hr_data.csv                 # Cleaned dataset (2,500 rows, 23 columns)
├── python/
│   └── data_cleaning.py                    # Cleaning pipeline & EDA summary
├── sql/
│   ├── database_creation.sql               # HR_Analytics schema, indexes & CSV import
│   ├── data_analysis.sql                   # Payroll, hiring trends, attrition & gender queries
│   └── ranking_queries.sql                 # Window function rankings & benchmarks
├── powerbi/
│   ├── DAX_Measures.dax                    # Core KPI, YoY growth & ranking measures
│   ├── PowerQuery_Transformations.pq       # M queries for employees & Dim_Calendar
│   ├── Dashboard_Build_Guide.md            # Visual layout & Power BI Desktop setup notes
│   └── HR_Analytics_Dashboard_Preview.html # Interactive 5-tab HTML preview
├── requirements.txt
└── README.md
```

## Key Findings

Across **2,500 employees** (**1,961 active**, **539 exited**; **21.56%** overall attrition) and **₹229.17 Cr** in annual payroll:

| Salary Rank | Hiring Rank | Department | Headcount | Avg Salary (LPA) | Total Payroll (INR) | Attrition % | Avg Exp (yrs) |
| :---: | :---: | :--- | :---: | :---: | :---: | :---: | :---: |
| 1 | 1 | Engineering | 625 (25.00%) | 12.03 | ₹75,21,05,500 | 21.44% | 4.19 |
| 2 | 2 | Sales | 429 (17.16%) | 10.09 | ₹43,28,46,500 | 27.51% | 4.88 |
| 3 | 6 | Finance | 215 (8.60%) | 9.63 | ₹20,70,00,000 | 11.16% | 4.57 |
| 4 | 3 | IT | 321 (12.84%) | 8.22 | ₹26,37,33,000 | 16.82% | 4.13 |
| 5 | 7 | Marketing | 179 (7.16%) | 8.21 | ₹14,70,45,000 | 23.46% | 3.85 |
| 6 | 8 | Human Resources | 152 (6.08%) | 7.43 | ₹11,29,57,000 | 19.08% | 4.24 |
| 7 | 4 | Operations | 310 (12.40%) | 7.41 | ₹22,98,57,500 | 18.39% | 3.99 |
| 8 | 5 | Customer Support | 269 (10.76%) | 5.43 | ₹14,61,25,000 | 30.11% | 3.34 |

- **Payroll concentration:** Engineering accounts for **32.82%** of total payroll (₹75.21 Cr) and **25.00%** of total headcount (625 employees).
- **Pay vs. experience:** Compensation scales strongly with tenure/experience (**r = 0.9029**), rising from **4.31 LPA** (Entry `0–2 yrs`) to **7.92 LPA** (`2–5 yrs`), **13.52 LPA** (`5–10 yrs`), and **23.38 LPA** (`10+ yrs`).
- **Pay dispersion:** Sales has the widest salary spread (**₹1.73 LPA – ₹39.35 LPA**, CV **71.67%**), driven by the gap between entry-level SDRs and VPs. Engineering averages **2.22x** the average salary of Customer Support.
- **Hiring cycle:** Hiring dipped slightly in 2020 (`149`, `-5.70%`), surged in 2021 (`345`, `+131.54%`), and peaked in **2022 (`452` hires)** before settling between 311 and 357 hires/year from 2023–2025 (258 through Nov 2026). Seasonally, **Q1 (Jan–Mar)** and **Q3 (Jul–Sep)** see the highest onboarding volume.
- **Attrition hotspots:** Customer Support (**30.11%**) and Sales (**27.51%**) show the highest turnover, while Finance (**11.16%**) and IT (**16.82%**) retain staff best.
- **Top-compensated roles:** VP of Sales (**29.97 LPA** avg), Financial Controller (**28.26 LPA**), Engineering Manager (**27.60 LPA**), Head of Marketing (**24.52 LPA**), and Director of Operations (**23.91 LPA**).

## Getting Started

```bash
# 1. Install Python dependencies and run cleaning
pip install -r requirements.txt
python python/data_cleaning.py

# 2. Create MySQL database and run queries
mysql -u root -p --local-infile=1 < sql/database_creation.sql
mysql -u root -p HR_Analytics < sql/data_analysis.sql
mysql -u root -p HR_Analytics < sql/ranking_queries.sql
```

To inspect the dashboard right away without Power BI Desktop, open `powerbi/HR_Analytics_Dashboard_Preview.html` in a browser. To assemble the `.pbix` file in Power BI Desktop, follow `powerbi/Dashboard_Build_Guide.md`.
