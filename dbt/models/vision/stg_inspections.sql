-- Expect iceberg.raw.inspections with: ts, station_id, sku, result ('good'|'defect'), defect_code, image_uri
select
  cast(event:ts as timestamp) as ts,
  cast(event:station_id as varchar) as station_id,
  cast(event:sku as varchar) as sku,
  lower(cast(event:result as varchar)) as result,
  cast(event:defect_code as varchar) as defect_code,
  cast(event:image_uri as varchar) as image_uri
from iceberg.raw.inspections
