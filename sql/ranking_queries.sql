-- Window function queries using RANK(), DENSE_RANK(), ROW_NUMBER(), and department benchmarks

USE HR_Analytics;

-- 1. Rank departments by average salary (ties share rank with gaps)
WITH dept_salary_summary AS (
    SELECT
        Department,
        COUNT(*) AS Employee_Count,
        ROUND(AVG(Salary), 2) AS Avg_Salary_INR,
        ROUND(AVG(Salary_LPA), 2) AS Avg_Salary_LPA
    FROM employees
    GROUP BY Department
)
SELECT
    RANK() OVER (ORDER BY Avg_Salary_INR DESC) AS Dept_Salary_Rank,
    Department,
    Employee_Count,
    Avg_Salary_INR,
    Avg_Salary_LPA
FROM dept_salary_summary
ORDER BY Dept_Salary_Rank, Department;

-- 2. Rank employees within each department using DENSE_RANK (no rank gaps on ties)
SELECT
    Employee_ID,
    Employee_Name,
    Department,
    Job_Title,
    Salary,
    Salary_LPA,
    DENSE_RANK() OVER (
        PARTITION BY Department
        ORDER BY Salary DESC
    ) AS Dept_Salary_Dense_Rank
FROM employees
ORDER BY Department, Dept_Salary_Dense_Rank, Employee_ID;

-- 3. Unique sequential numbering within each department using ROW_NUMBER
SELECT
    Employee_ID,
    Employee_Name,
    Department,
    Job_Title,
    Salary,
    ROW_NUMBER() OVER (
        PARTITION BY Department
        ORDER BY Salary DESC, Experience_Years DESC, Employee_ID ASC
    ) AS Dept_Salary_Row_Num
FROM employees
ORDER BY Department, Dept_Salary_Row_Num;

-- 4. Top 5 highest-paid employees per department
WITH ranked_employees AS (
    SELECT
        Employee_ID,
        Employee_Name,
        Department,
        Job_Title,
        Experience_Years,
        Salary,
        Salary_LPA,
        DENSE_RANK() OVER (
            PARTITION BY Department
            ORDER BY Salary DESC
        ) AS Salary_Dense_Rank,
        ROW_NUMBER() OVER (
            PARTITION BY Department
            ORDER BY Salary DESC, Experience_Years DESC, Employee_ID ASC
        ) AS Row_Num
    FROM employees
)
SELECT
    Department,
    Row_Num AS Top_Position,
    Salary_Dense_Rank,
    Employee_ID,
    Employee_Name,
    Job_Title,
    Experience_Years,
    Salary,
    Salary_LPA
FROM ranked_employees
WHERE Row_Num <= 5
ORDER BY Department, Top_Position;

-- 5. Job titles ranked by average salary
WITH job_title_stats AS (
    SELECT
        Job_Title,
        Department,
        COUNT(*) AS Headcount,
        ROUND(AVG(Salary), 2) AS Avg_Salary_INR,
        ROUND(AVG(Salary_LPA), 2) AS Avg_Salary_LPA
    FROM employees
    GROUP BY Job_Title, Department
)
SELECT
    RANK() OVER (ORDER BY Avg_Salary_INR DESC) AS Title_Rank,
    DENSE_RANK() OVER (ORDER BY Avg_Salary_INR DESC) AS Title_Dense_Rank,
    Job_Title,
    Department,
    Headcount,
    Avg_Salary_INR,
    Avg_Salary_LPA
FROM job_title_stats
ORDER BY Title_Rank, Job_Title;

-- 6. Departments ranked by total hiring volume
WITH dept_hiring AS (
    SELECT
        Department,
        COUNT(*) AS Total_Hires,
        SUM(CASE WHEN Employment_Status = 'Active' THEN 1 ELSE 0 END) AS Active_Headcount,
        SUM(CASE WHEN Employment_Status = 'Exited' THEN 1 ELSE 0 END) AS Exited_Count
    FROM employees
    GROUP BY Department
)
SELECT
    RANK() OVER (ORDER BY Total_Hires DESC) AS Hiring_Rank,
    DENSE_RANK() OVER (ORDER BY Total_Hires DESC) AS Hiring_Dense_Rank,
    Department,
    Total_Hires,
    Active_Headcount,
    Exited_Count
FROM dept_hiring
ORDER BY Hiring_Rank, Department;

-- 7. Employees earning above their department's average salary
WITH dept_benchmarks AS (
    SELECT
        Employee_ID,
        Employee_Name,
        Department,
        Job_Title,
        Experience_Years,
        Salary,
        ROUND(AVG(Salary) OVER (PARTITION BY Department), 2) AS Dept_Avg_Salary
    FROM employees
)
SELECT
    Employee_ID,
    Employee_Name,
    Department,
    Job_Title,
    Experience_Years,
    Salary,
    Dept_Avg_Salary,
    ROUND(Salary - Dept_Avg_Salary, 2) AS Above_Avg_By_INR,
    ROUND((Salary - Dept_Avg_Salary) * 100.0 / Dept_Avg_Salary, 2) AS Pct_Above_Dept_Avg
FROM dept_benchmarks
WHERE Salary > Dept_Avg_Salary
ORDER BY Department, Above_Avg_By_INR DESC;

-- 8. Side-by-side comparison of ROW_NUMBER, RANK, DENSE_RANK, and company-wide rank
SELECT
    Employee_ID,
    Employee_Name,
    Department,
    Job_Title,
    Salary,
    ROUND(AVG(Salary) OVER (PARTITION BY Department), 2) AS Dept_Avg_Salary,
    ROW_NUMBER() OVER (PARTITION BY Department ORDER BY Salary DESC, Employee_ID ASC) AS Dept_Row_Number,
    RANK() OVER (PARTITION BY Department ORDER BY Salary DESC) AS Dept_Rank,
    DENSE_RANK() OVER (PARTITION BY Department ORDER BY Salary DESC) AS Dept_Dense_Rank,
    RANK() OVER (ORDER BY Salary DESC) AS Company_Wide_Salary_Rank
FROM employees
ORDER BY Company_Wide_Salary_Rank, Department
LIMIT 50;
