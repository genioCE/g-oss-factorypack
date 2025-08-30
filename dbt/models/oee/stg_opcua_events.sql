-- Expect raw JSON events landed to iceberg.raw.opcua_events with fields:
-- name (line), ts (ms), state (RUN/IDLE/STOP), speed, good_count, reject_count
with src as (
  select
    cast(event:ts as timestamp) as ts,
    cast(event:name as varchar) as line_name,
    cast(upper(event:state) as varchar) as state,
    cast(event:speed as double) as speed,
    cast(event:good_count as bigint) as good_count,
    cast(event:reject_count as bigint) as reject_count
  from iceberg.raw.opcua_events
)
select * from src
