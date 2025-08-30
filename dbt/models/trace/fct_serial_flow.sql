{{ config(materialized='table') }}
with s as (select * from {{ ref('stg_scanner_events') }} ),
ordered as (
  select *, row_number() over (partition by serial, station_id order by ts) as rn
  from s where serial is not null
)
select serial, station_id,
       min(case when rn=1 then ts end) as ts_first,
       max(ts) as ts_last,
       count(*) as scans
from ordered
group by 1,2
