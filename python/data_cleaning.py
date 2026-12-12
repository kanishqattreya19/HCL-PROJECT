"""
HR data cleaning and exploratory summary script.

Reads raw_hr_data.csv, fixes duplicates, formatting issues, invalid values,
and outliers, adds derived columns for SQL/Power BI, and saves cleaned_hr_data.csv.
"""

from pathlib import Path
import re
import numpy as np
import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_CSV = PROJECT_ROOT / "dataset" / "raw_hr_data.csv"
CLEAN_CSV = PROJECT_ROOT / "dataset" / "cleaned_hr_data.csv"

# Reference date used to calculate tenure for currently active employees
SNAPSHOT_DATE = pd.Timestamp("2026-12-01")

DEPT_LOOKUP = {
    "engineering": "Engineering",
    "engg": "Engineering",
    "eng": "Engineering",
    "it": "IT",
    "i.t.": "IT",
    "information technology": "IT",
    "sales": "Sales",
    "sales & bd": "Sales",
    "operations": "Operations",
    "ops": "Operations",
    "customer support": "Customer Support",
    "customer care": "Customer Support",
    "support": "Customer Support",
    "cs": "Customer Support",
    "finance": "Finance",
    "fin": "Finance",
    "marketing": "Marketing",
    "mktg": "Marketing",
    "human resources": "Human Resources",
    "hr": "Human Resources",
    "h.r.": "Human Resources",
}

GENDER_LOOKUP = {
    "m": "Male",
    "male": "Male",
    "f": "Female",
    "female": "Female",
    "nb": "Non-Binary",
    "non-binary": "Non-Binary",
    "non binary": "Non-Binary",
}

STATUS_LOOKUP = {
    "active": "Active",
    "exited": "Exited",
    "resigned": "Exited",
    "left": "Exited",
    "terminated": "Exited",
}

TYPE_LOOKUP = {
    "full-time": "Full-Time",
    "full time": "Full-Time",
    "ft": "Full-Time",
    "part-time": "Part-Time",
    "part time": "Part-Time",
    "pt": "Part-Time",
    "contract": "Contract",
    "contractor": "Contract",
    "intern": "Intern",
}


def parse_date(val):
    if pd.isna(val):
        return pd.NaT
    s = str(val).strip()
    if not s:
        return pd.NaT

    for fmt in ("%Y-%m-%d", "%d/%m/%Y", "%m-%d-%Y", "%d-%b-%Y", "%Y/%m/%d"):
        try:
            return pd.to_datetime(s, format=fmt)
        except ValueError:
            pass
    return pd.to_datetime(s, errors="coerce")


def parse_salary(val):
    if pd.isna(val):
        return np.nan
    s = str(val).strip()
    if not s or s.upper() in {"N/A", "NA", "TBD", "UNKNOWN", "NULL", "-"}:
        return np.nan

    # Strip rupee/dollar signs, commas, spaces, and trailing 'INR'
    cleaned = re.sub(r"[₹$,\s]|INR", "", s, flags=re.IGNORECASE)
    try:
        return float(cleaned)
    except ValueError:
        return np.nan


def clean_hr_dataset(raw_path: Path, out_path: Path) -> pd.DataFrame:
    if not raw_path.exists():
        raise FileNotFoundError(f"Could not find raw dataset at {raw_path}")

    df = pd.read_csv(raw_path, dtype=str, keep_default_na=True)
    raw_count = len(df)
    print(f"Loaded {raw_count} rows from {raw_path.name}")

    expected_cols = {
        "Employee_ID", "Employee_Name", "Gender", "Age", "Department",
        "Job_Title", "Joining_Date", "Exit_Date", "Employment_Status",
        "Salary", "Experience_Years", "Location", "Employment_Type",
    }
    missing = expected_cols - set(df.columns)
    if missing:
        raise ValueError(f"Missing expected columns: {sorted(missing)}")

    # Trim extra whitespace across text columns and normalize blank strings to NaN
    for col in df.columns:
        df[col] = df[col].str.strip().replace({"": np.nan, "nan": np.nan, "None": np.nan})

    # Drop exact duplicates first, then any lingering duplicate Employee_IDs
    df = df.drop_duplicates().drop_duplicates(subset=["Employee_ID"], keep="first").copy()
    print(f"Removed {raw_count - len(df)} duplicate rows ({len(df)} unique employees left)")

    # Standardize categorical columns
    df["Department"] = (
        df["Department"].str.lower().map(DEPT_LOOKUP).fillna(df["Department"].str.title())
    )
    df["Gender"] = df["Gender"].str.lower().map(GENDER_LOOKUP).fillna("Not Disclosed")
    df["Employment_Status"] = df["Employment_Status"].str.lower().map(STATUS_LOOKUP).fillna("Active")
    df["Employment_Type"] = df["Employment_Type"].str.lower().map(TYPE_LOOKUP)
    df["Location"] = df["Location"].apply(
        lambda x: "Delhi NCR" if isinstance(x, str) and x.lower() == "delhi ncr" else (x.title() if isinstance(x, str) else x)
    )
    df["Employee_Name"] = df["Employee_Name"].str.title()

    # Standardize dates and fix inconsistent exit dates
    df["Joining_Date"] = df["Joining_Date"].apply(parse_date)
    df["Exit_Date"] = df["Exit_Date"].apply(parse_date)
    df.loc[df["Employment_Status"] == "Active", "Exit_Date"] = pd.NaT

    bad_exit = (
        (df["Employment_Status"] == "Exited")
        & df["Exit_Date"].notna()
        & (df["Exit_Date"] < df["Joining_Date"])
    )
    df.loc[bad_exit, "Exit_Date"] = df.loc[bad_exit, "Joining_Date"] + pd.Timedelta(days=90)

    # Convert numeric fields and blank out clearly invalid entries before imputation
    df["Age"] = pd.to_numeric(df["Age"], errors="coerce")
    df["Experience_Years"] = pd.to_numeric(df["Experience_Years"], errors="coerce")
    df["Salary"] = df["Salary"].apply(parse_salary)

    bad_age = df["Age"].notna() & ((df["Age"] < 18) | (df["Age"] > 65))
    bad_sal = df["Salary"].notna() & (df["Salary"] < 100000)
    bad_exp = df["Experience_Years"].notna() & ((df["Experience_Years"] < 0) | (df["Experience_Years"] > 45))

    print(f"Flagged invalid values -> Age: {bad_age.sum()}, Salary: {bad_sal.sum()}, Experience: {bad_exp.sum()}")
    df.loc[bad_age, "Age"] = np.nan
    df.loc[bad_sal, "Salary"] = np.nan
    df.loc[bad_exp, "Experience_Years"] = np.nan

    # Impute missing categoricals with mode and missing numerics with role/dept medians
    for col in ["Location", "Employment_Type"]:
        df[col] = df[col].fillna(df[col].mode(dropna=True)[0])

    for col in ["Age", "Experience_Years", "Salary"]:
        role_med = df.groupby(["Department", "Job_Title"])[col].transform("median")
        dept_med = df.groupby("Department")[col].transform("median")
        df[col] = df[col].fillna(role_med).fillna(dept_med).fillna(df[col].median())

    # Keep Age consistent with Experience_Years
    df["Age"] = np.maximum(df["Age"], np.ceil(df["Experience_Years"] + 19)).round(0).astype(int)
    df["Experience_Years"] = df["Experience_Years"].round(1)
    df["Salary"] = df["Salary"].round(0).astype("int64")

    # Handle salary outliers: cap extreme data-entry spikes (> 60 LPA) at role 95th percentile,
    # while keeping genuine senior high earners flagged via per-department IQR
    extreme_mask = df["Salary"] > 6000000
    role_p95 = df.loc[~extreme_mask].groupby(["Department", "Job_Title"])["Salary"].quantile(0.95).to_dict()
    dept_p95 = df.loc[~extreme_mask].groupby("Department")["Salary"].quantile(0.95).to_dict()

    for idx in df[extreme_mask].index:
        dept = df.loc[idx, "Department"]
        title = df.loc[idx, "Job_Title"]
        cap = role_p95.get((dept, title), dept_p95.get(dept, 3500000))
        df.loc[idx, "Salary"] = int(round(cap, -3))

    q1 = df.groupby("Department")["Salary"].transform(lambda s: s.quantile(0.25))
    q3 = df.groupby("Department")["Salary"].transform(lambda s: s.quantile(0.75))
    iqr = q3 - q1
    df["Is_Salary_Outlier"] = (df["Salary"] > q3 + 1.5 * iqr) | (df["Salary"] < np.maximum(0, q1 - 1.5 * iqr))
    print(f"Capped {extreme_mask.sum()} extreme spikes; {df['Is_Salary_Outlier'].sum()} IQR outliers flagged")

    # Derived columns for SQL & Power BI
    df["Salary_LPA"] = (df["Salary"] / 100000.0).round(2)
    df["Salary_Band"] = pd.cut(
        df["Salary_LPA"],
        bins=[-0.01, 3.0, 6.0, 10.0, 15.0, float("inf")],
        labels=["0-3 LPA", "3-6 LPA", "6-10 LPA", "10-15 LPA", "15+ LPA"],
    ).astype(str)

    df["Joining_Year"] = df["Joining_Date"].dt.year.astype(int)
    df["Joining_Month"] = df["Joining_Date"].dt.month.astype(int)
    df["Joining_Month_Name"] = df["Joining_Date"].dt.strftime("%b")
    df["Joining_Quarter"] = "Q" + df["Joining_Date"].dt.quarter.astype(str)

    df["Age_Group"] = pd.cut(
        df["Age"], bins=[17, 25, 35, 45, 70], labels=["18-25", "26-35", "36-45", "46-65"]
    ).astype(str)
    df["Experience_Level"] = pd.cut(
        df["Experience_Years"],
        bins=[-0.01, 2.0, 5.0, 10.0, 50.0],
        labels=["Entry (0-2 yrs)", "Mid (2-5 yrs)", "Senior (5-10 yrs)", "Lead/Exec (10+ yrs)"],
    ).astype(str)

    end_dates = df["Exit_Date"].fillna(SNAPSHOT_DATE)
    df["Tenure_Years"] = ((end_dates - df["Joining_Date"]).dt.days / 365.25).clip(lower=0).round(2)

    df["Joining_Date"] = df["Joining_Date"].dt.strftime("%Y-%m-%d")
    df["Exit_Date"] = df["Exit_Date"].dt.strftime("%Y-%m-%d").fillna("")

    df = df.sort_values("Employee_ID").reset_index(drop=True)

    # Sanity checks before saving
    assert df["Employee_ID"].is_unique
    assert df["Salary"].notna().all() and (df["Salary"] >= 100000).all()
    assert df["Age"].between(18, 65).all()
    assert (df["Experience_Years"] >= 0).all()

    df.to_csv(out_path, index=False, encoding="utf-8")
    print(f"Saved cleaned dataset to {out_path} ({len(df)} rows, {len(df.columns)} columns)")
    return df


def print_eda(df: pd.DataFrame) -> None:
    dept_stats = (
        df.groupby("Department")
        .agg(
            Employees=("Employee_ID", "count"),
            Avg_Salary=("Salary", "mean"),
            Avg_Exp=("Experience_Years", "mean"),
            Exited=("Employment_Status", lambda s: (s == "Exited").sum()),
        )
        .sort_values("Avg_Salary", ascending=False)
    )
    dept_stats["Attrition_%"] = (dept_stats["Exited"] / dept_stats["Employees"] * 100).round(2)
    dept_stats["Avg_Salary"] = dept_stats["Avg_Salary"].round(0).astype(int)
    dept_stats["Avg_Exp"] = dept_stats["Avg_Exp"].round(2)

    print("\nDepartment Summary:")
    print(dept_stats.to_string())


if __name__ == "__main__":
    cleaned_df = clean_hr_dataset(RAW_CSV, CLEAN_CSV)
    print_eda(cleaned_df)
