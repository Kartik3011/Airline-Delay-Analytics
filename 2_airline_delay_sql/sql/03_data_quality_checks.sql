-- =====================================================================
-- Airline Delay Analytics  |  Step 3: data quality & integrity checks
-- =====================================================================

use airline_delay;

-- 1. row counts
select 'fact_flight_performance' as table_name, count(*) as row_count, 171426 as expected from fact_flight_performance
union all select 'fact_delay_cause', count(*), 857130 from fact_delay_cause;

-- fact_delay_cause must have exactly 5 rows (one per cause) for every performance row
select (select count(*) from fact_delay_cause) - 5 * (select count(*) from fact_flight_performance) as diff_should_be_0;

-- 2. orphan keys: fact rows with no matching dimension row (the fks should already prevent this)
select 'perf -> dim_date' as check_name, count(*) as orphans from fact_flight_performance f left join dim_date d on d.date_key = f.date_key where d.date_key is null
union all select 'perf -> dim_carrier', count(*) from fact_flight_performance f left join dim_carrier c on c.carrier_key = f.carrier_key where c.carrier_key is null
union all select 'perf -> dim_airport', count(*) from fact_flight_performance f left join dim_airport a on a.airport_key = f.airport_key where a.airport_key is null
union all select 'cause -> dim_delay_cause', count(*) from fact_delay_cause f left join dim_delay_cause c on c.cause_key = f.cause_key where c.cause_key is null;

-- 3. dimension members that are never used (a dimension row with no facts)
select 'airports with no flights' as check_name, count(*) as n from dim_airport a left join fact_flight_performance f on f.airport_key = a.airport_key where f.airport_key is null
union all select 'carriers with no flights', count(*) from dim_carrier c left join fact_flight_performance f on f.carrier_key = c.carrier_key where f.carrier_key is null
union all select 'months with no flights', count(*) from dim_date d left join fact_flight_performance f on f.date_key = d.date_key where f.date_key is null;

-- 4. duplicate grain (the unique keys prevent it, this just proves it)
select count(*) as duplicate_grain_rows from (
    select date_key, carrier_key, airport_key from fact_flight_performance
    group by date_key, carrier_key, airport_key having count(*) > 1
) x;

-- 5. totals: must match the notebook
select sum(arr_flights) as total_flights, sum(arr_del15) as total_delayed,
    sum(arr_cancelled) as total_cancelled, sum(arr_diverted) as total_diverted, sum(arr_delay_min) as total_delay_minutes
from fact_flight_performance;

-- 6. business rule checks (all should be 0)
select sum(arr_cancelled > arr_flights) as cancelled_gt_flights, sum(arr_diverted > arr_flights) as diverted_gt_flights,
    sum(arr_del15 > arr_flights) as delayed_gt_flights, sum(arr_del15 = 0 and arr_delay_min > 0) as minutes_without_delayed_flights
from fact_flight_performance;

-- 7. missing coordinates (map visual in power bi needs them) - expect 0 after the isn/pbi patch in 02_load_data
select count(*) as airports_without_coordinates from dim_airport where latitude is null or longitude is null;

-- 8. the model is joined correctly: a star query gives the same flights total
select sum(f.arr_flights) as flights_via_star_joins
from fact_flight_performance f
join dim_date d on d.date_key = f.date_key
join dim_carrier c on c.carrier_key = f.carrier_key
join dim_airport a on a.airport_key = f.airport_key;
