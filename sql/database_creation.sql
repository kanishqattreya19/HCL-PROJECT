-- Database setup and CSV import for HR_Analytics (MySQL 8.0)

CREATE DATABASE IF NOT EXISTS HR_Analytics
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE HR_Analytics;

DROP TABLE IF EXISTS employees;

CREATE TABLE employees (
    Employee_ID        VARCHAR(20)    NOT NULL,
    Employee_Name      VARCHAR(100)   NOT NULL,
    Gender             VARCHAR(20)    NOT NULL,
    Age                INT            NOT NULL,
    Department         VARCHAR(50)    NOT NULL,
    Job_Title          VARCHAR(100)   NOT NULL,
    Joining_Date       DATE           NOT NULL,
    Exit_Date          DATE           NULL,
    Employment_Status  VARCHAR(20)    NOT NULL,
    Salary             DECIMAL(12, 2) NOT NULL,
    Experience_Years   DECIMAL(4, 1)  NOT NULL,
    Location           VARCHAR(50)    NOT NULL,
    Employment_Type    VARCHAR(30)    NOT NULL,
    Is_Salary_Outlier  TINYINT(1)     NOT NULL DEFAULT 0,
    Salary_LPA         DECIMAL(6, 2)  NOT NULL,
    Salary_Band        VARCHAR(20)    NOT NULL,
    Joining_Year       INT            NOT NULL,
    Joining_Month      INT            NOT NULL,
    Joining_Month_Name VARCHAR(10)    NOT NULL,
    Joining_Quarter    VARCHAR(5)     NOT NULL,
    Age_Group          VARCHAR(15)    NOT NULL,
    Experience_Level   VARCHAR(30)    NOT NULL,
    Tenure_Years       DECIMAL(5, 2)  NOT NULL,
    PRIMARY KEY (Employee_ID),
    CHECK (Age BETWEEN 18 AND 65),
    CHECK (Salary > 0),
    CHECK (Experience_Years >= 0)
);

CREATE INDEX idx_emp_department ON employees (Department);
CREATE INDEX idx_emp_joining_date ON employees (Joining_Date);
CREATE INDEX idx_emp_status ON employees (Employment_Status);
CREATE INDEX idx_emp_dept_salary ON employees (Department, Salary DESC);

-- Bulk import cleaned_hr_data.csv
-- Make sure local_infile is enabled (SET GLOBAL local_infile = 1;) or use MySQL Workbench import wizard.
LOAD DATA LOCAL INFILE 'dataset/cleaned_hr_data.csv'
INTO TABLE employees
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    Employee_ID,
    Employee_Name,
    Gender,
    Age,
    Department,
    Job_Title,
    Joining_Date,
    @raw_exit_date,
    Employment_Status,
    Salary,
    Experience_Years,
    Location,
    Employment_Type,
    @raw_outlier,
    Salary_LPA,
    Salary_Band,
    Joining_Year,
    Joining_Month,
    Joining_Month_Name,
    Joining_Quarter,
    Age_Group,
    Experience_Level,
    Tenure_Years
)
SET
    Exit_Date = NULLIF(TRIM(@raw_exit_date), ''),
    Is_Salary_Outlier = CASE
        WHEN LOWER(TRIM(@raw_outlier)) IN ('true', '1', 'yes') THEN 1
        ELSE 0
    END;

-- Quick sanity check after loading
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT Employee_ID) AS unique_employees,
    COUNT(DISTINCT Department) AS total_departments,
    SUM(CASE WHEN Exit_Date IS NULL THEN 1 ELSE 0 END) AS active_without_exit_date,
    MIN(Joining_Date) AS earliest_hire,
    MAX(Joining_Date) AS latest_hire
FROM employees;
