// Power Query (M) queries for Power BI Desktop

// 1. employees: loads dataset/cleaned_hr_data.csv and adds sort-order helper columns
let
    // Point this to your local clone of the repository
    FilePath = "C:\Projects\HR-Analytics\dataset\cleaned_hr_data.csv",
    Source = Csv.Document(
        File.Contents(FilePath),
        [Delimiter = ",", Columns = 23, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
    TypedColumns = Table.TransformColumnTypes(
        PromotedHeaders,
        {
            {"Employee_ID", type text},
            {"Employee_Name", type text},
            {"Gender", type text},
            {"Age", Int64.Type},
            {"Department", type text},
            {"Job_Title", type text},
            {"Joining_Date", type date},
            {"Exit_Date", type date},
            {"Employment_Status", type text},
            {"Salary", Int64.Type},
            {"Experience_Years", type number},
            {"Location", type text},
            {"Employment_Type", type text},
            {"Is_Salary_Outlier", type logical},
            {"Salary_LPA", type number},
            {"Salary_Band", type text},
            {"Joining_Year", Int64.Type},
            {"Joining_Month", Int64.Type},
            {"Joining_Month_Name", type text},
            {"Joining_Quarter", type text},
            {"Age_Group", type text},
            {"Experience_Level", type text},
            {"Tenure_Years", type number}
        }
    ),
    AddSalaryBandOrder = Table.AddColumn(
        TypedColumns,
        "Salary_Band_Order",
        each
            if [Salary_Band] = "0-3 LPA" then 1
            else if [Salary_Band] = "3-6 LPA" then 2
            else if [Salary_Band] = "6-10 LPA" then 3
            else if [Salary_Band] = "10-15 LPA" then 4
            else 5,
        Int64.Type
    ),
    AddExperienceLevelOrder = Table.AddColumn(
        AddSalaryBandOrder,
        "Experience_Level_Order",
        each
            if [Experience_Level] = "Entry (0-2 yrs)" then 1
            else if [Experience_Level] = "Mid (2-5 yrs)" then 2
            else if [Experience_Level] = "Senior (5-10 yrs)" then 3
            else 4,
        Int64.Type
    )
in
    AddExperienceLevelOrder


// 2. Dim_Calendar: date dimension linked 1:* to employees[Joining_Date]
let
    StartDate = #date(2018, 1, 1),
    EndDate = #date(2026, 12, 31),
    DayCount = Duration.Days(EndDate - StartDate) + 1,
    DateList = List.Dates(StartDate, DayCount, #duration(1, 0, 0, 0)),
    CalendarTable = Table.FromList(DateList, Splitter.SplitByNothing(), {"Date"}, null, ExtraValues.Error),
    TypedDate = Table.TransformColumnTypes(CalendarTable, {{"Date", type date}}),
    AddYear = Table.AddColumn(TypedDate, "Year", each Date.Year([Date]), Int64.Type),
    AddMonthNum = Table.AddColumn(AddYear, "Month Number", each Date.Month([Date]), Int64.Type),
    AddMonthName = Table.AddColumn(AddMonthNum, "Month Name", each Date.ToText([Date], "MMM"), type text),
    AddQuarter = Table.AddColumn(AddMonthName, "Quarter", each "Q" & Number.ToText(Date.QuarterOfYear([Date])), type text),
    AddYearMonth = Table.AddColumn(AddQuarter, "Year-Month", each Date.ToText([Date], "yyyy-MM"), type text)
in
    AddYearMonth
