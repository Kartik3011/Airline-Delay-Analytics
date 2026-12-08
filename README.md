# US Airline Delay Analytics

An end-to-end data analytics project on ten years of US flight delays: **Python** cleaning, a **MySQL** star schema with 17 business queries, a four-page **Power BI** dashboard, an **Excel** workbook with PivotTables, and a presentation.

**The question:** which airlines and airports run late, why does it happen, and what does it cost?

## Dashboard

### Overview
![Overview](images/dashboard_overview.png)

### Airlines
![Airlines](images/dashboard_airlines.png)

### Airports
![Airports](images/dashboard_airports.png)

### Causes
![Causes](images/dashboard_causes.png)

## Excel Dashboard
![Airlines](images/excel.png)

## Key Findings

| Finding | Number |
|---|---|
| Flights analysed | 62M+ |
| Flights that arrived 15+ min late | 11.3M+ (18.3%) |
| Cancelled flights | 2.1% |
| Average delay per late flight | 63.9 minutes |
| Estimated cost of delays ($100 per minute) | $72.7 billion |

1. **Delays are mostly the airline's own operations, not weather.** Late aircraft (39%) and air carrier issues (34%) make up 73% of delay minutes. Weather is only 5%
2. **Budget airlines are the least punctual.** Ultra-low-cost airlines are late 23 % of the time vs 16 % for legacy airlines
3. **A few hubs drive the pain.** Among large airports, Newark, San Francisco and LaGuardia are the worst. Salt Lake City (13 %) is the best
4. **Delays came back stronger after COVID.** The delay rate fell to 10% during COVID, then reached 20% in 2022 and 22% in 2023
5. **Summer and December are the worst months.** June is the worst at 22%, September the best at 14%.

## Tools Used

| Step | Tool | What I did |
|---|---|---|
| 1 | Python (pandas, Jupyter) | Cleaned the raw file, explored the data, exported 6 star-schema tables |
| 2 | MySQL | Built the database, loaded the data, checked integrity, wrote 17 queries and 5 views |
| 3 | Power BI | Built a four page dashboard with DAX measures and linked slicers |
| 4 | Excel | Built PivotTables and a one page summary with findings |
| 5 | PowerPoint | Presented the project and findings |

## Data

- **Source:** US Bureau of Transportation Statistics, "Airline Delay and Cancellation Causes", downloaded from Kaggle.
- **Period:** August 2013 to August 2023
- **Grain:** one row per airline, per airport, per month
- **Size:** 171,666 raw rows became 171,426 clean rows (21 airlines, 391 airports)

### Cleaning steps
- Dropped 240 rows that were completely blank
- Kept one latest name for each airport code and split city and state out of the airport name
- Found 3 rows where cause minutes differ from total delay minutes (723 minutes in total). Kept them and noted it.

## Database Design

A **galaxy (fact constellation) schema**: two fact tables sharing four dimension tables.

![Star schema](images/star_schema.png)

| Table | Rows |
|---|---|
| dim_date | 121 |
| dim_carrier | 21 |
| dim_airport | 391 |
| dim_delay_cause | 5 |
| fact_flight_performance | 171,426 |
| fact_delay_cause | 857,130 |

The 7 foreign keys, read from information_schema:

![Foreign keys](images/foreign_keys.png)

## SQL Highlights

The 17 queries in 04_business_queries.sql use:
- Window functions: RANK(), ROW_NUMBER(), LAG()
- CTEs for largeairport rankings and COVID before and after comparisons
- Conditional aggregation with CASE for regionby season 
- Views for reporting

**Rule used everywhere:** rates are SUM(delayed) / SUM(flights), never an average of row percentages, because that would overweight small airports.

## Data Checks

The same totals match in every tool:

| Check | Result |
|---|---|
| Total flights (Python, MySQL, Power BI, Excel) | 62,146,805 |
| Delay rate (all four tools) | 18.3% |

## Folder Structure

```
Flight Delay Project/
├── raw_data/                    original CSV from Kaggle
├── cleaned_data/                6 star schema CSVs + 1 flat CSV
├── 1_Airline_Delay_EDA_python.ipynb
├── 2_airline_delay_sql/
│   ├── 01_create_schema.sql
│   ├── 02_load_data.sql
│   ├── 03_data_quality_checks.sql
│   ├── 04_business_queries.sql
│   ├── 05_views.sql
│   └── README_SQL.txt
├── 3_Dashboard.pbix
├── 4_Airline_Delay_Excel.xlsx
├── 5_Airline_Delay_Project.pptx
└── images/                      screenshots 
```

## How to Run

1. **Python:** open 1_Airline_Delay_EDA_python.ipynb in Jupyter and run all cells. It reads raw_data and writes cleaned_data
2. **MySQL:** run the files in 2_airline_delay_sql in order, from 01 to 05. In 02_load_data.sql, change the folder path to where cleaned_data is on your computer. 
3. **Power BI:** open 3_Dashboard.pbix in Power BI Desktop.
4. **Excel:** open 4_Airline_Delay_Excel.xlsx. The PivotTables are on the Pivots sheet.

## Notes

- "Delay" means a flight that arrived 15 or more minutes late.
- Delay minutes only count flights that were delayed 15+ minutes, so the $72.7 billion cost is a minimum.
