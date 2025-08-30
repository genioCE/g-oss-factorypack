{{ config(materialized='table') }}
with s as (select * from {{ ref('stg_opcua_events') }}),
bucket as (
  select
    line_name,
    date_trunc('minute', ts) as minute,
    state,
    count(*) as samples
  from s
  group by 1,2,3
),
ranked as (
  select
    line_name, minute,
    state, samples,
    row_number() over (partition by line_name, minute order by samples desc) as rn
  from bucket
)
select line_name, minute as ts_minute, state
from ranked
where rn=1
