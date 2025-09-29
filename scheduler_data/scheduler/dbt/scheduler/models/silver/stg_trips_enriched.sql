{{ config(
    materialized='view'
) }}

select
    t.*,
    pu."Zone" as pickup_zone,
    pu."Borough" as pickup_borough,
    do."Zone" as dropoff_zone,
    do."Borough" as dropoff_borough
from {{ ref('stg_trips') }} t
left join {{ source('RAW', 'ZONES_TRIPDATA') }} pu
    on t."PULocationID" = pu."LocationID"
left join {{ source('RAW', 'ZONES_TRIPDATA') }} do
    on t."DOLocationID" = do."LocationID"