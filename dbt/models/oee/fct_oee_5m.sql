{{ config(materialized='table') }}
-- Simplified OEE: A = %RUN minutes; P = avg speed / ideal; Q = good/(good+reject)
with states as (
  select line_name, date_trunc('minute', ts_minute) as minute, state
  from {{ ref('fct_machine_states') }}
),
five as (
  select line_name, date_trunc('minute', minute) minute, state
  from states
),
roll as (
  select line_name, date_trunc('minute', minute) as minute,
         sum(case when state='RUN' then 1 else 0 end) as run_samples,
         count(*) as total_samples
  from five
  group by 1,2
),
perf as (
  select line_name, date_trunc('minute', ts) as minute,
         avg(speed) as avg_speed
  from {{ ref('stg_opcua_events') }}
  group by 1,2
),
qual as (
  select line_name, date_trunc('minute', ts) as minute,
         max(good_count) as good_max,
         max(reject_count) as reject_max
  from {{ ref('stg_opcua_events') }}
  group by 1,2
),
joined as (
  select r.line_name, date_trunc('minute', r.minute) as minute,
         r.run_samples, r.total_samples,
         p.avg_speed,
         q.good_max, q.reject_max
  from roll r
  left join perf p on p.line_name=r.line_name and p.minute=r.minute
  left join qual q on q.line_name=r.line_name and q.minute=r.minute
),
agg5 as (
  select line_name, date_trunc('minute', minute) as minute5,
         sum(run_samples) as run_samples,
         sum(total_samples) as total_samples,
         avg(avg_speed) as avg_speed,
         max(good_max) as good_max,
         max(reject_max) as reject_max
  from joined
  group by 1,2
)
select
  line_name,
  minute5,
  cast(run_samples as double)/nullif(total_samples,0) as availability,
  (avg_speed / 100.0) as performance, -- assume 100 ideal for demo
  cast(greatest(good_max,0) as double) / nullif(greatest(good_max,0)+greatest(reject_max,0),0) as quality,
  (cast(run_samples as double)/nullif(total_samples,0)) * (avg_speed/100.0) *
    (cast(greatest(good_max,0) as double) / nullif(greatest(good_max,0)+greatest(reject_max,0),0)) as oee
from agg5
