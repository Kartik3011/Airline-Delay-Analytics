-- =====================================================================
-- Airline Delay Analytics  |  Step 4: business questions answered in SQL
-- Rates are always sum(delayed) / sum(flights), never an average of row rates.
-- "Delay rate" = share of arriving flights that were 15+ minutes late.
-- =====================================================================

use airline_delay;

-- q1. Network headline KPIs
select sum(arr_flights) as total_flights,sum(arr_del15) as delayed_flights,
    round(100.0 * sum(arr_del15)/ sum(arr_flights), 2) as delay_rate_pct,round(100.0*sum(arr_cancelled)/sum(arr_flights),2) as cancel_rate_pct,
    round(100.0 * sum(arr_diverted)/ sum(arr_flights), 2) as divert_rate_pct,round(1.0*sum(arr_delay_min) / sum(arr_del15), 1) as avg_delay_min_per_delayed_flight
from fact_flight_performance;

-- q2. Yearly trend with year over year change (lag)
with yearly as (select d.`year`,count(distinct d.date_key) as months_in_year, sum(f.arr_flights) as flights,
        round(100.0*sum(f.arr_del15)/sum(f.arr_flights), 2) as delay_rate_pct,
        round(100.0* sum(f.arr_cancelled)/ sum(f.arr_flights), 2) as cancel_rate_pct
    from fact_flight_performance f join dim_date d on d.date_key = f.date_key group by d.`year`
)
select `year`, months_in_year, flights, delay_rate_pct,
    round(delay_rate_pct - lag(delay_rate_pct) over (order by `year`), 2) as delay_rate_change_pts,
    cancel_rate_pct
from yearly order by `year`;

-- q3. airline league table (airlines with 500k+ flights only, so the ranking is fair)
select rank() over (order by 1.0 * sum(f.arr_del15)/ sum(f.arr_flights)) as punctuality_rank, 
    c.carrier_name, c.carrier_type, sum(f.arr_flights) as flights,
round(100.0 * sum(f.arr_del15)/sum(f.arr_flights), 2) as delay_rate_pct,round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct,
round(1.0 * sum(f.arr_delay_min)/ sum(f.arr_del15), 1) as avg_delay_min
from fact_flight_performance f join dim_carrier c on c.carrier_key = f.carrier_key group by c.carrier_key, c.carrier_name, c.carrier_type
having sum(f.arr_flights) >= 500000 order by punctuality_rank;

-- q4. airline type comparison
select c.carrier_type, sum(f.arr_flights) as flights, round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct,
    round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct, round(1.0 * sum(f.arr_delay_min) / sum(f.arr_del15), 1) as avg_delay_min
from fact_flight_performance f join dim_carrier c on c.carrier_key = f.carrier_key
group by c.carrier_type order by delay_rate_pct desc;

-- q5. worst 10 and best 10 of the large airports (union of two ranked ctes)
with large_airports as (
    select a.airport_code, a.city, a.state, sum(f.arr_flights) as flights,
round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct, round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct
from fact_flight_performance f join dim_airport a on a.airport_key = f.airport_key
    where a.size_tier = 'large' group by a.airport_key, a.airport_code, a.city, a.state
),
ranked as (
    select l.*, row_number() over (order by delay_rate_pct desc) as rn_worst, row_number() over (order by delay_rate_pct asc) as rn_best  from large_airports l
)
select 'worst 10' as list_name, rn_worst as position, airport_code, city, state, flights, delay_rate_pct, cancel_rate_pct from ranked where rn_worst <= 10
union all
select 'best 10', rn_best, airport_code, city, state, flights, delay_rate_pct, cancel_rate_pct from ranked where rn_best <= 10
order by list_name desc, position;

-- q6. delay causes: share of total minutes and minutes per delayed flight
select c.cause_name, c.cause_group, sum(fc.delay_minutes) as delay_minutes,
round(100.0*sum(fc.delay_minutes)/ sum(sum(fc.delay_minutes)) over (), 1) as minutes_share_pct, round(sum(fc.delayed_flights), 0) as delayed_flights,
round(1.0*sum(fc.delay_minutes)/ sum(fc.delayed_flights), 1) as avg_min_per_flight from fact_delay_cause fc
join dim_delay_cause c on c.cause_key=fc.cause_key group by c.cause_key, c.cause_name, c.cause_group order by delay_minutes desc;

-- q7. cause mix by airline type 
select ca.carrier_type,
round(100.0*sum(case when dc.cause_code= 'carrier' then fc.delay_minutes else 0 end)/ sum(fc.delay_minutes), 1) as air_carrier_pct,
round(100.0*sum(case when dc.cause_code= 'weather' then fc.delay_minutes else 0 end)/sum(fc.delay_minutes), 1) as weather_pct,
round(100.0*sum(case when dc.cause_code ='nas' then fc.delay_minutes else 0 end)/sum(fc.delay_minutes), 1) as nas_pct,
round(100.0*sum(case when dc.cause_code= 'security' then fc.delay_minutes else 0 end) / sum(fc.delay_minutes), 1) as security_pct,
round(100.0*sum(case when dc.cause_code= 'late_aircraft' then fc.delay_minutes else 0 end)/ sum(fc.delay_minutes), 1) as late_aircraft_pct
from fact_delay_cause fc join dim_delay_cause dc on dc.cause_key = fc.cause_key join dim_carrier ca on ca.carrier_key = fc.carrier_key
group by ca.carrier_type order by ca.carrier_type;

-- q8. seasonality: delay rate by calendar month with rank
select d.month_num, d.month_name, round(100.0* sum(f.arr_del15)/sum(f.arr_flights), 2) as delay_rate_pct, rank() over (order by 1.0 * sum(f.arr_del15) / sum(f.arr_flights) desc) as worst_month_rank
from fact_flight_performance f join dim_date d on d.date_key = f.date_key group by d.month_num, d.month_name order by d.month_num;

-- q9. covid periods side by side
select d.covid_period, count(distinct d.date_key) as months, round(1.0 * sum(f.arr_flights) / count(distinct d.date_key), 0) as flights_per_month,
round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct, round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct
from fact_flight_performance f join dim_date d on d.date_key = f.date_key
group by d.covid_period order by min(d.date_key);

-- q10. did each airline recover? pre-covid vs post-covid delay rate (only airlines that report in both periods)
with period_rates as (
    select c.carrier_name,
        sum(case when d.covid_period = 'pre-covid' then f.arr_flights else 0 end) as pre_flights, sum(case when d.covid_period = 'pre-covid' then f.arr_del15 else 0 end) as pre_delayed,
	sum(case when d.covid_period = 'post-covid' then f.arr_flights else 0 end) as post_flights,sum(case when d.covid_period = 'post-covid' then f.arr_del15 else 0 end) as post_delayed
    from fact_flight_performance f
    join dim_date d on d.date_key = f.date_key join dim_carrier c on c.carrier_key = f.carrier_key
    group by c.carrier_key, c.carrier_name )
select carrier_name,
round(100.0* pre_delayed / pre_flights, 2) as pre_covid_delay_pct,
round(100.0*post_delayed / post_flights, 2) as post_covid_delay_pct, round(100.0 * post_delayed / post_flights - 100.0 * pre_delayed / pre_flights, 2) as change_pts
from period_rates where pre_flights >= 100000 and post_flights >= 100000 order by change_pts desc;

-- q11. airports that got worse: 2019 vs 2022 (airports with 50k+ flights in both years)
with airport_year as (
select a.airport_code, a.city,
sum(case when d.`year` = 2019 then f.arr_flights else 0 end) as flights_2019,
sum(case when d.`year`= 2019 then f.arr_del15 else 0 end) as delayed_2019,
sum(case when d.`year`= 2022 then f.arr_flights else 0 end) as flights_2022,
sum(case when d.`year`= 2022 then f.arr_del15 else 0 end) as delayed_2022
from fact_flight_performance f join dim_date d on d.date_key = f.date_key join dim_airport a on a.airport_key = f.airport_key
    where d.`year` in (2019, 2022) group by a.airport_key, a.airport_code, a.city
),
changes as (
    select airport_code, city,
round(100.0 * delayed_2019 / flights_2019, 2) as delay_pct_2019,
round(100.0 * delayed_2022 / flights_2022, 2) as delay_pct_2022,
round(100.0 * delayed_2022 / flights_2022 - 100.0 * delayed_2019 / flights_2019, 2) as change_pts from airport_year where flights_2019 >= 50000 and flights_2022 >= 50000
)
select rank() over (order by change_pts desc) as worsened_rank, c.*
from changes c order by worsened_rank limit 10;

-- q12. rolling 12-month delay rate for the whole network 

with monthly as (
    select d.date_key, d.yr_month, sum(f.arr_flights) as flights, sum(f.arr_del15) as delayed
    from fact_flight_performance f
    join dim_date d on d.date_key = f.date_key
    group by d.date_key, d.yr_month
)
select yr_month, round(100.0 * delayed / flights, 2) as monthly_delay_pct, round(100.0 * sum(delayed) over w / sum(flights) over w, 2) as rolling_12m_delay_pct
from monthly
window w as (order by date_key rows between 11 preceding and current row)
order by date_key;

-- q13. region x season delay rate (data behind a heatmap)
select a.region,
round(100.0* sum(case when d.season='winter' then f.arr_del15 else 0 end)/sum(case when d.season= 'winter' then f.arr_flights else 0 end),2) as winter_pct,
round(100.0*sum(case when d.season='spring' then f.arr_del15 else 0 end)/sum(case when d.season= 'spring' then f.arr_flights else 0 end),2) as spring_pct,
round(100.0 *sum(case when d.season='summer' then f.arr_del15 else 0 end)/ sum(case when d.season= 'summer' then f.arr_flights else 0 end), 2) as summer_pct,
round(100.0 * sum(case when d.season = 'fall' then f.arr_del15 else 0 end) / sum(case when d.season = 'fall' then f.arr_flights else 0 end), 2) as fall_pct
from fact_flight_performance f join dim_date d on d.date_key = f.date_key join dim_airport a on a.airport_key = f.airport_key
group by a.region order by a.region;

-- q14. at each large airport, which airline is the worst? (row_number per airport)
-- only airline airport pairs with 20k+ flights, so tiny samples don't win
with pair_stats as (
    select a.airport_code, a.city, c.carrier_name, sum(f.arr_flights) as flights,
        round(100.0 * sum(f.arr_del15) / sum(f.arr_flights), 2) as delay_rate_pct
    from fact_flight_performance f
    join dim_airport a on a.airport_key = f.airport_key
    join dim_carrier c on c.carrier_key = f.carrier_key
    where a.size_tier = 'large'
    group by a.airport_key, a.airport_code, a.city, c.carrier_key, c.carrier_name
    having sum(f.arr_flights) >= 20000
),
ranked as (
    select p.*, row_number() over (partition by airport_code order by delay_rate_pct desc) as rn from pair_stats p
)
select airport_code, city, carrier_name as worst_airline_there, flights, delay_rate_pct
from ranked where rn = 1 order by delay_rate_pct desc limit 15;

-- q15. reliability quadrant: airlines worse than the network on both delays and cancellations
-- (cte for the network average, then a cross join to compare)
with network as (
    select 1.0 * sum(arr_del15) / sum(arr_flights) as net_delay, 1.0 * sum(arr_cancelled) / sum(arr_flights) as net_cancel
    from fact_flight_performance),
carriers as (
    select c.carrier_name, c.carrier_type, sum(f.arr_flights) as flights,1.0 * sum(f.arr_del15) / sum(f.arr_flights) as delay_rate,
1.0 * sum(f.arr_cancelled) / sum(f.arr_flights) as cancel_rate
from fact_flight_performance f join dim_carrier c on c.carrier_key = f.carrier_key
    group by c.carrier_key, c.carrier_name, c.carrier_type
)
select ca.carrier_name, ca.carrier_type, ca.flights,
    round(100.0 * ca.delay_rate, 2) as delay_rate_pct, round(100.0 * ca.cancel_rate, 2) as cancel_rate_pct
from carriers ca cross join network n
where ca.delay_rate > n.net_delay and ca.cancel_rate > n.net_cancel and ca.flights >= 100000
order by ca.delay_rate desc;

-- q16. the 5 worst months for cancellations
select d.yr_month, sum(f.arr_flights) as flights, sum(f.arr_cancelled) as cancelled,
    round(100.0 * sum(f.arr_cancelled) / sum(f.arr_flights), 2) as cancel_rate_pct
from fact_flight_performance f
join dim_date d on d.date_key = f.date_key
group by d.date_key, d.yr_month order by cancel_rate_pct desc limit 5;

-- q17. which airlines are most hurt by weather?
select c.carrier_name, sum(fc.delay_minutes) as total_delay_minutes,
round(100.0*sum(case when dc.cause_code='weather' then fc.delay_minutes else 0 end)/sum(fc.delay_minutes), 1) as weather_share_pct,
round(100.0*sum(case when dc.cause_code='late_aircraft' then fc.delay_minutes else 0 end)/sum(fc.delay_minutes), 1) as late_aircraft_share_pct
from fact_delay_cause fc join dim_carrier c on c.carrier_key = fc.carrier_key join dim_delay_cause dc on dc.cause_key = fc.cause_key group by c.carrier_key, c.carrier_name
having sum(fc.delay_minutes) >= 10000000 order by weather_share_pct desc;
