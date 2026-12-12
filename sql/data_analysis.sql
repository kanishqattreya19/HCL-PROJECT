-- Core HR analytics queries covering headcount, compensation, hiring trends, and attrition

USE HR_Analytics;

-- 1. Total headcount, active vs exited split, and overall attrition rate
SELECT
    COUNT(*) AS Total_Employees,
    SUM(CASE WHEN Employment_Status = 'Active' THEN 1 ELSE 0 END) AS Active_Employees,
    SUM(CASE WHEN Employment_Status = 'Exited' THEN 1 ELSE 0 END) AS Exited_Employees,
    ROUND(
        SUM(CASE WHEN Employment_Status = 'Exited' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS Overall_Attrition_Rate_Pct
FROM employees;

-- 2. Employee distribution by department
SELECT
    Department,
    COUNT(*) AS Employee_Count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS Workforce_Share_Pct
FROM employees
GROUP BY Department
ORDER BY Employee_Count DESC;

-- 3. Average salary and total payroll share by department
SELECT
    Department,
    COUNT(*) AS Employee_Count,
    ROUND(AVG(Salary), 2) AS Avg_Salary_INR,
    ROUND(AVG(Salary_LPA), 2) AS Avg_Salary_LPA,
    ROUND(SUM(Salary), 2) AS Total_Payroll_INR,
    ROUND(SUM(Salary) * 100.0 / SUM(SUM(Salary)) OVER (), 2) AS Payroll_Share_Pct
FROM employees
GROUP BY Department
ORDER BY Avg_Salary_INR DESC;

-- 4. Department with the highest average salary
SELECT
    Department,
    ROUND(AVG(Salary), 2) AS Highest_Avg_Salary_INR,
    ROUND(AVG(Salary_LPA), 2) AS Highest_Avg_Salary_LPA
FROM employees
GROUP BY Department
ORDER BY Highest_Avg_Salary_INR DESC
LIMIT 1;

-- 5. Salary spread (min, max, range, std dev) across departments
SELECT
    Department,
    MIN(Salary) AS Min_Salary_INR,
    MAX(Salary) AS Max_Salary_INR,
    (MAX(Salary) - MIN(Salary)) AS Salary_Range_INR,
    ROUND(STDDEV_POP(Salary), 2) AS Salary_Std_Dev_INR,
    ROUND(AVG(Salary), 2) AS Avg_Salary_INR
FROM employees
GROUP BY Department
ORDER BY Salary_Range_INR DESC;

-- 6a. Yearly hiring volume and YoY growth
WITH yearly_hires AS (
    SELECT
        Joining_Year,
        COUNT(*) AS New_Hires
    FROM employees
    GROUP BY Joining_Year
)
SELECT
    Joining_Year,
    New_Hires,
    LAG(New_Hires) OVER (ORDER BY Joining_Year) AS Prev_Year_Hires,
    ROUND(
        (New_Hires - LAG(New_Hires) OVER (ORDER BY Joining_Year)) * 100.0
        / NULLIF(LAG(New_Hires) OVER (ORDER BY Joining_Year), 0),
        2
    ) AS YoY_Hiring_Growth_Pct
FROM yearly_hires
ORDER BY Joining_Year;

-- 6b. Monthly hiring seasonality across calendar months
SELECT
    Joining_Month,
    Joining_Month_Name,
    COUNT(*) AS Total_Hires,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS Share_Of_Hires_Pct
FROM employees
GROUP BY Joining_Month, Joining_Month_Name
ORDER BY Joining_Month;

-- 6c. Year-month granular hiring trend
SELECT
    DATE_FORMAT(Joining_Date, '%Y-%m') AS Year_Month_Hired,
    COUNT(*) AS Monthly_Hires
FROM employees
GROUP BY DATE_FORMAT(Joining_Date, '%Y-%m')
ORDER BY Year_Month_Hired;

-- 7. Highest-paid job titles by average salary
SELECT
    Job_Title,
    Department,
    COUNT(*) AS Employee_Count,
    ROUND(AVG(Salary), 2) AS Avg_Salary_INR,
    ROUND(AVG(Salary_LPA), 2) AS Avg_Salary_LPA,
    MAX(Salary) AS Max_Salary_INR
FROM employees
GROUP BY Job_Title, Department
ORDER BY Avg_Salary_INR DESC
LIMIT 15;

-- 8. Gender breakdown per department
SELECT
    Department,
    Gender,
    COUNT(*) AS Employee_Count,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY Department),
        2
    ) AS Dept_Gender_Pct
FROM employees
GROUP BY Department, Gender
ORDER BY Department, Employee_Count DESC;

-- 9. Joined vs exited counts and attrition rate by department
SELECT
    Department,
    COUNT(*) AS Total_Joined,
    SUM(CASE WHEN Employment_Status = 'Active' THEN 1 ELSE 0 END) AS Currently_Active,
    SUM(CASE WHEN Employment_Status = 'Exited' THEN 1 ELSE 0 END) AS Total_Exited,
    ROUND(
        SUM(CASE WHEN Employment_Status = 'Exited' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS Attrition_Rate_Pct
FROM employees
GROUP BY Department
ORDER BY Attrition_Rate_Pct DESC;

-- 10. Average experience and tenure by department
SELECT
    Department,
    ROUND(AVG(Experience_Years), 2) AS Avg_Experience_Years,
    MIN(Experience_Years) AS Min_Experience_Years,
    MAX(Experience_Years) AS Max_Experience_Years,
    ROUND(AVG(Tenure_Years), 2) AS Avg_Tenure_Years,
    ROUND(AVG(Salary), 2) AS Avg_Salary_INR
FROM employees
GROUP BY Department
ORDER BY Avg_Experience_Years DESC;
