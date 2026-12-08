=====================================================================
 AIRLINE DELAY PROJECT  -  SQL PART  (README)
=====================================================================

WHAT IS THIS?
  The MySQL part of the project. It takes the 6 clean csv files made by the
  Python notebook, builds a database called  airline_delay,  checks the data,
  and answers business questions with SQL.


---------------------------------------------------------------------
 1. THE FILES  (run them in this order)
---------------------------------------------------------------------
  01_create_schema.sql        Builds the empty database and the 6 tables
                              with primary keys, foreign keys and checks.

  02_load_data.sql            Fills the tables from the csv files.
                              (change the folder path to yours first)

  03_data_quality_checks.sql  Proves the data is correct: row counts,
                              no orphan keys, no duplicates, totals match.

  04_business_queries.sql     17 business questions answered in SQL.

  05_views.sql                5 ready-made views (one flat table, monthly
                              KPIs, airline scorecard, airport scorecard,
                              delay cause detail).


---------------------------------------------------------------------
 2. THE TABLES (star schema)
---------------------------------------------------------------------
  Think of it like this:
    - "dim" tables = descriptions (who, where, when, why)
    - "fact" tables = numbers (flights, delays, minutes)


  Table                             Rows      
  ---------------                  ---------  
  dim_date                          121 
  dim_carrier                       21   
  dim_airport                       391    
  dim_delay_cause                    5    
  fact_flight_performance           171426   
  fact_delay_cause                  857130 

  (Two fact tables sharing the same dimensions = galaxy schema)


---------------------------------------------------------------------
 3. HOW TO RUN IT (MySQL Workbench)
---------------------------------------------------------------------
  Step 1  Open MySQL Workbench and connect to your local server.
  Step 2  Open 01_create_schema.sql, run all
  Step 3  Open 02_load_data.sql and make sure the 6 folder paths are right.
          The loading can take about a minute.
  Step 4  The last query shows the row counts. They must be:
              121 / 21 / 391 / 5 / 171426 / 857130
  Step 5  Run 03_data_quality_checks.sql.
 Expected answers:
              - orphan checks .............. all 0
              - duplicate grain rows ....... 0
              - total_flights .............. 62146805
              - total_delayed .............. 11375095
              - total_delay_minutes ........ 726758355
              - airports without coordinates 0
  Step 6  Run 04_business_queries.sql one query at a time
  Step 7  Run 05_views.sql.

---------------------------------------------------------------------
 4. IF SOMETHING GOES WRONG
---------------------------------------------------------------------
  Error 2068  "LOAD DATA LOCAL INFILE file request rejected"
     -> Workbench blocks local files. Fix:
        a) Run once as admin:   SET GLOBAL local_infile = 1;
        b) Home screen -> right click your connection -> Edit Connection
           -> Advanced tab -> "Others" box -> type:  OPT_LOCAL_INFILE=1
        c) DISCONNECT and reconnect (an open connection ignores the change).

  "Cannot add or update a child row" (foreign key error)
     -> You loaded a fact table before the dimensions. Run 01 again and
        load in the order of the file (dimensions first, then facts).

  Numbers do not match the expected ones
     -> Run 01 again (it drops and recreates the database) and reload.


---------------------------------------------------------------------
 5. GOOD TO KNOW
---------------------------------------------------------------------
  - The column "yr_month" in dim_date is named like that because
    "year_month" is a reserved word in MySQL.

  - Two airports (ISN, PBI) were not found in the airport coordinate list.
    Their coordinates are added by a small UPDATE at the end of file 02.

  - The 7th csv (airline_delay_clean_flat.csv) is NOT loaded on purpose.
    It is the same data as one wide table. The view vw_flight_performance
    gives the same shape from the 6 tables with no duplicate data.

  - Rates are always  SUM(delayed) / SUM(flights),  never an average of
    row percentages (that would be wrong for small airports).

  - Delay rate = share of arriving flights that were 15+ minutes late.

=====================================================================
 NEXT STEP:  Power BI
=====================================================================
