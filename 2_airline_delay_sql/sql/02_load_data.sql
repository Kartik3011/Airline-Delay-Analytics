-- =====================================================================
-- Airline Delay Analytics  |  Step 2: load the csv files exported by the notebook
-- =====================================================================
--   1) Used -> SET GLOBAL local_infile = 1;
--   2) Added this in manage connections: OPT_LOCAL_INFILE=1
--   3) Change the folder path below 

-- Note
--   dimensions are loaded first, then facts (otherwise the foreign keys fail)
-- ==================================================================

use airline_delay;
set autocommit = 0;
SET GLOBAL local_infile = 1;

-- dim_date
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/dim_date.csv' into table dim_date
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(date_key, `date`, `year`, quarter, month_num, month_name, month_short, yr_month, season, @covid)
set covid_period = trim(trailing '\r' from @covid);

-- dim_carrier
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/dim_carrier.csv' into table dim_carrier
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(carrier_key, carrier_code, carrier_name, carrier_type, first_reported, @last_rep)
set last_reported = trim(trailing '\r' from @last_rep);

-- dim_airport
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/dim_airport.csv' into table dim_airport
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(airport_key, airport_code, airport_name, city, state, region, size_tier, @lat, @lon, @elev)
set latitude = nullif(trim(@lat), ''), longitude = nullif(trim(@lon), ''),
-- elevation is written as 393.0 in the csv, so round it before it goes into an int column
elevation_ft = round(nullif(trim(trailing '\r' from @elev), ''));

-- dim_delay_cause
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/dim_delay_cause.csv' into table dim_delay_cause
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(cause_key, cause_code, cause_name, @grp)
set cause_group = trim(trailing '\r' from @grp);

commit;

-- fact_flight_performance
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/fact_flight_performance.csv' into table fact_flight_performance
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(performance_id, date_key, carrier_key, airport_key, arr_flights, arr_del15, arr_cancelled, arr_diverted, @delay_min)
set arr_delay_min = trim(trailing '\r' from @delay_min);

commit;

-- fact_delay_cause (857k rows - takes a minute)
load data local infile 'C:/Users/troze/OneDrive/Desktop/K/Imarticus/Flight Delay project/cleaned_data/fact_delay_cause.csv' into table fact_delay_cause
fields terminated by ',' optionally enclosed by '"' lines terminated by '\n' ignore 1 lines
(delay_id, date_key, carrier_key, airport_key, cause_key, delayed_flights, @mins)
set delay_minutes = trim(trailing '\r' from @mins);

commit;
set autocommit = 1;

select 'dim_date' as table_name, count(*) from dim_date
union all select 'dim_carrier', count(*) from dim_carrier
union all select 'dim_airport', count(*) from dim_airport
union all select 'dim_delay_cause', count(*) from dim_delay_cause
union all select 'fact_flight_performance', count(*) from fact_flight_performance
union all select 'fact_delay_cause', count(*) from fact_delay_cause;

-- optional patch: 2 airports had no match in ourairports (isn and pbi).
-- values below are from public airport data, double checking them on ourairports.com
update dim_airport set latitude = 26.683201, longitude = -80.095596, elevation_ft = 19 where airport_code = 'pbi' and latitude is null;
update dim_airport set latitude = 48.177898, longitude = -103.641998, elevation_ft = 1982 where airport_code = 'isn' and latitude is null;

select airport_code, city, latitude, longitude from dim_airport where latitude is null; -- expect 0 rows