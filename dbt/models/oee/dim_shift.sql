{{ config(materialized='table') }}
-- Simple shift calendar: 3x8h; adjust as needed
with minutes as (
  select sequence(date_trunc('day', current_timestamp) - interval '7' day, date_trunc('day', current_timestamp) + interval '7' day, interval '1' minute) as m
),
expl as (
  select x as ts from minutes cross join unnest(m) as t(x)
),
shifts as (
  select ts,
    case
      when extract(hour from ts) between 6 and 13 then 'Shift A'
      when extract(hour from ts) between 14 and 21 then 'Shift B'
      else 'Shift C'
    end as shift_name
  from expl
)
select * from shifts
