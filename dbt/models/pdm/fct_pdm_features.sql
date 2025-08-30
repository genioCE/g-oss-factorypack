{{ config(materialized='table') }}
with s as (select * from {{ ref('stg_vibration') }} ),
feat as (
  select machine_id, date_trunc('minute', ts) as minute,
         avg(accel_rms) as accel_rms_avg,
         stddev(accel_rms) as accel_rms_std,
         avg(temp_c) as temp_c_avg
  from s
  group by 1,2
)
select * from feat
