-- =====================================================================
-- Airline Delay Analytics  |  Step 5: reporting views
-- Handy for Excel pivots 
-- =====================================================================

use airline_delay;

-- flat "one big table" - every performance row with its dimension attributes
create or replace view vw_flight_performance as
select f.performance_id, d.`date`, d.`year`, d.quarter, d.month_num, d.month_name, d.season, d.covid_period,
    c.carrier_code, c.carrier_name, c.carrier_type, a.airport_code, a.airport_name, a.city, a.state, a.region, a.size_tier, a.latitude, a.longitude,
f.arr_flights, f.arr_del15, f.arr_cancelled, f.arr_diverted, f.arr_delay_min
from fact_flight_performance f join dim_date d on d.date_key = f.date_key join dim_carrier c on c.carrier_key = f.carrier_key
join dim_airport a on a.airport_key = f.airport_key;

-- one row per month with the network KPIs
create or replace view vw_monthly_kpi as
select d.date_key, d.`date`, d.`year`, d.month_name, d.season, d.covid_period,
sum(f.arr_flights) as flights, sum(f.arr_del15) as delayed_flights, sum(f.arr_cancelled) as cancelled_flights,
round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct, round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct
from fact_flight_performance f join dim_date d on d.date_key = f.date_key
group by d.date_key, d.`date`, d.`year`, d.month_name, d.season, d.covid_period;

-- one row per airline, whole period
create or replace view vw_carrier_scorecard as
select c.carrier_code, c.carrier_name, c.carrier_type, sum(f.arr_flights) as flights, sum(f.arr_del15) as delayed_flights,
round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct,
round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct, round(1.0 * sum(f.arr_delay_min) / sum(f.arr_del15), 1) as avg_delay_min
from fact_flight_performance f join dim_carrier c on c.carrier_key = f.carrier_key group by c.carrier_key, c.carrier_code, c.carrier_name, c.carrier_type;

-- one row per airport, whole period
create or replace view vw_airport_scorecard as
select a.airport_code, a.airport_name, a.city, a.state, a.region, a.size_tier, a.latitude, a.longitude,
sum(f.arr_flights) as flights, sum(f.arr_del15) as delayed_flights,
round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct, round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct
from fact_flight_performance f join dim_airport a on a.airport_key = f.airport_key
group by a.airport_key, a.airport_code, a.airport_name, a.city, a.state, a.region, a.size_tier, a.latitude, a.longitude;

-- cause detail: one row per month x airline x airport x cause with names attached
create or replace view vw_delay_cause_detail as
select d.`date`, d.`year`, d.season, d.covid_period, c.carrier_name, c.carrier_type,
    a.airport_code, a.region, a.size_tier, dc.cause_name, dc.cause_group, fc.delayed_flights, fc.delay_minutes
from fact_delay_cause fc join dim_date d on d.date_key = fc.date_key
join dim_carrier c on c.carrier_key = fc.carrier_key join dim_airport a on a.airport_key = fc.airport_key
join dim_delay_cause dc on dc.cause_key = fc.cause_key;

select * from vw_carrier_scorecard order by delay_rate_pct desc;