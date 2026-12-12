# Power BI Dashboard Notes

This folder holds the Power Query transformations, DAX measures, report layout notes, and a browser preview (`HR_Analytics_Dashboard_Preview.html`) for the HR Analytics dashboard.

## Setup in Power BI Desktop

1. Open **Power BI Desktop** -> **Get Data** -> **Blank Query** -> **Advanced Editor**.
2. Paste the `employees` query from `PowerQuery_Transformations.pq` and update `FilePath` to point to `dataset/cleaned_hr_data.csv` on your machine.
3. Repeat for `Dim_Calendar`, then link `Dim_Calendar[Date]` (1) -> `employees[Joining_Date]` (*) in **Model View**.
4. Set **Sort by column**:
   - `Salary_Band` -> `Salary_Band_Order`
   - `Experience_Level` -> `Experience_Level_Order`
   - `Joining_Month_Name` -> `Joining_Month`
5. Create a `_Measures` table (**Enter Data**) and add the formulas from `DAX_Measures.dax`.

## Color Palette

- Primary Navy: `#0F2942`
- Corporate Blue: `#2563EB`
- Teal: `#0D9488`
- Amber: `#D97706`
- Coral / Attrition: `#DC2626`
- Page Canvas: `#F4F6F9`

## Report Pages & Slicers

Sync five slicers across every page: `Department`, `Gender`, `Job_Title`, `Joining_Year`, and `Employment_Status`.

1. **Executive Overview**
   - Top KPI cards: Total Employees, Average Salary (LPA), Total Departments, Total Hires, Attrition Rate, Average Experience.
   - Clustered bar chart of average salary by department, line + column chart for yearly hires and YoY growth, status donut chart, and a department summary matrix.

2. **Salary Analysis**
   - Average salary by department, Min vs Max salary comparison, Salary Band distribution (`0-3 LPA` to `15+ LPA`), Experience vs Salary scatter plot, and Top 10 highest-paid employees table.

3. **Hiring Trends**
   - Year-wise hiring line chart, month-wise seasonality bar chart, department-wise stacked hiring breakdown, and YoY growth trend.

4. **Workforce Analysis**
   - Department headcount bar chart, Gender donut chart, Employment Type donut chart, Experience Level distribution, and Active vs Exited stacked comparison.

5. **Ranking Analysis**
   - Department salary ranking table, Top 5 employees per department (`Employee Salary Rank in Dept <= 5`), Top 10 job titles by average salary, and department hiring ranking.
