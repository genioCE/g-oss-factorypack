{{ config(materialized='table') }}
with s as (select * from {{ ref('stg_inspections') }} )
select
  station_id, sku, date_trunc('minute', ts) as minute,
  count_if(result='good') as good_count,
  count_if(result='defect') as defect_count
from s
group by 1,2,3
