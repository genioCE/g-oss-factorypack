-- Expect iceberg.raw.scanner_events with: ts, station_id, serial, lot_id, event ('enter'|'exit')
select
  cast(event:ts as timestamp) as ts,
  cast(event:station_id as varchar) as station_id,
  cast(event:serial as varchar) as serial,
  cast(event:lot_id as varchar) as lot_id,
  lower(cast(event:event as varchar)) as event
from iceberg.raw.scanner_events
