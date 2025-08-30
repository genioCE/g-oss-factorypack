{{ config(materialized='table') }}
-- Simple z-score > 3 as anomaly (demo only)
with f as (select * from {{ ref('fct_pdm_features') }} ),
stat as (
  select machine_id,
         avg(accel_rms_avg) as mu,
         stddev(accel_rms_avg) as sigma
  from f
  group by 1
),
z as (
  select f.machine_id, f.minute,
         (f.accel_rms_avg - s.mu) / nullif(s.sigma,0) as z_accel
  from f join stat s using (machine_id)
)
select machine_id, minute, z_accel,
       case when abs(z_accel) > 3 then true else false end as is_anomaly
from z
