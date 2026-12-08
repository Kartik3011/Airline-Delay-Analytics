-- =====================================================================
-- Airline Delay Analytics
-- Run order: 01_create_schema -> 02_load_data -> 03_data_quality_checks -> 04_business_queries -> 05_views
-- =====================================================================

drop database if exists airline_delay;
create database airline_delay;
use airline_delay;

-- DIMENSION TABLES

create table dim_date (
    date_key int not null, `date` date not null, `year` smallint  not null,
     quarter char(2) not null,          
month_num tinyint not null,
    month_name varchar(10) not null, month_short char(3) not null,yr_month char(7) not null,season varchar(6) not null,
    covid_period  varchar(10)  not null, constraint pk_dim_date primary key (date_key),constraint uq_dim_date_date unique (`date`),
    constraint ck_dim_date_month check (month_num between 1 and 12),
    constraint ck_dim_date_covid check (covid_period in ('pre-covid', 'covid', 'post-covid'))
);

-- one row per airline 
create table dim_carrier (
    carrier_key int not null, carrier_code varchar(3) not null,
    carrier_name varchar(50) not null, carrier_type varchar(20) not null,
    first_reported date not null, last_reported date not null,
    constraint pk_dim_carrier primary key (carrier_key),
    constraint uq_dim_carrier_code unique (carrier_code),
    constraint ck_dim_carrier_type check (carrier_type in ('legacy', 'low-cost', 'ultra-low-cost', 'regional'))
) engine=innodb;

-- one row per airport
create table dim_airport (
    airport_key int not null, airport_code varchar(3) not null, -- 3-letter iata code
    airport_name varchar(100) not null,
    city varchar(60) not null, state char(2) not null, -- state / territory code
    region varchar(12) not null, -- northeast / midwest / south / west / territories
    size_tier varchar(6) not null, -- large / medium / small
    latitude decimal(9,6) null, longitude decimal(9,6) null, elevation_ft int null,
    constraint pk_dim_airport primary key (airport_key),
    constraint uq_dim_airport_code unique (airport_code),
    constraint ck_dim_airport_tier check (size_tier in ('large', 'medium', 'small')),
    constraint ck_dim_airport_lat check (latitude is null or latitude between -90 and 90),
    constraint ck_dim_airport_lon check (longitude is null or longitude between -180 and 180)
) engine=innodb;

-- one row per delay cause
create table dim_delay_cause (
    cause_key int not null, cause_code varchar(20) not null,cause_name varchar(40) not null, cause_group varchar(40) not null,
    constraint pk_dim_delay_cause primary key (cause_key),constraint uq_dim_delay_cause_code unique (cause_code)
) engine=innodb;

-- fact tables
-- grain: month x airline x airport (171,426 rows)
create table fact_flight_performance (
    performance_id int not null,date_key int not null, carrier_key int not null, airport_key int not null,
    arr_flights int not null, arr_del15 int not null, arr_cancelled int not null, arr_diverted int not null, arr_delay_min int not null,
    constraint pk_fact_perf primary key (performance_id),
    -- the grain: one row per month + airline + airport
    constraint uq_fact_perf_grain unique (date_key, carrier_key, airport_key),
constraint fk_perf_date foreign key (date_key) references dim_date (date_key),constraint fk_perf_carrier foreign key (carrier_key) references dim_carrier (carrier_key),
constraint fk_perf_airport foreign key (airport_key) references dim_airport (airport_key),
constraint ck_perf_nonneg check (arr_flights >= 0 and arr_del15 >= 0 and arr_cancelled >= 0 and arr_diverted >= 0 and arr_delay_min >= 0),
constraint ck_perf_del15 check (arr_del15 <= arr_flights)
) engine=innodb;

-- grain: month x airline x airport x cause (857,130 rows = 5 x the table above)
create table fact_delay_cause (
    delay_id int not null,
date_key int not null, carrier_key int not null, airport_key int not null, cause_key int not null,
delayed_flights decimal(10,2) not null, -- decimals: a flight with 2 causes is split
delay_minutes int not null,
constraint pk_fact_cause primary key (delay_id),
constraint uq_fact_cause_grain unique (date_key, carrier_key, airport_key, cause_key),constraint fk_cause_date foreign key (date_key) references dim_date (date_key),
constraint fk_cause_carrier foreign key (carrier_key) references dim_carrier (carrier_key),
constraint fk_cause_airport foreign key (airport_key) references dim_airport (airport_key),
constraint fk_cause_cause foreign key (cause_key) references dim_delay_cause (cause_key),
constraint ck_cause_nonneg check (delayed_flights >= 0 and delay_minutes >= 0)) engine=innodb;

-- extra indexes for the joins the reports use most
-- (the unique grain keys above already cover date_key -> carrier_key -> airport_key lookups)
create index ix_perf_airport on fact_flight_performance (airport_key);
create index ix_perf_carrier on fact_flight_performance (carrier_key);
create index ix_cause_airport on fact_delay_cause (airport_key);
create index ix_cause_carrier on fact_delay_cause (carrier_key);
create index ix_cause_cause on fact_delay_cause (cause_key);

-- quick check: list the tables and the foreign keys that connect them
show tables;
select table_name, constraint_name, referenced_table_name
from information_schema.referential_constraints
where constraint_schema = 'airline_delay'
order by table_name, constraint_name;