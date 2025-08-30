{{ config(materialized='table') }}
with s as (select * from {{ ref('stg_scanner_events') }} ),
ordered as (
  select *, row_number() over (partition by lot_id, station_id order by ts) as rn
  from s where lot_id is not null
)
select lot_id, station_id,
       min(case when rn=1 then ts end) as ts_first,
       max(ts) as ts_last,
       count(*) as scans
from ordered
group by 1,2
