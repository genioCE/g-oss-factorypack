-- Expect iceberg.raw.vibration with: ts, machine_id, accel_rms (g), temp_c
select
  cast(event:ts as timestamp) as ts,
  cast(event:machine_id as varchar) as machine_id,
  cast(event:accel_rms as double) as accel_rms,
  cast(event:temp_c as double) as temp_c
from iceberg.raw.vibration
