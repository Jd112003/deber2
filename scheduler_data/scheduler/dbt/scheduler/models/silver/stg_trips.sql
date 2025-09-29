{{ config(
    materialized='incremental',
    unique_key=['service_type', 'pickup_datetime', 'vendor_id', 'pickup_location_id', 'dropoff_location_id']
) }}

with yellow as (
    select
        cast("VendorID" as int) as vendor_id,
        -- Standardize timezone to UTC
        convert_timezone('America/New_York', 'UTC', cast("tpep_pickup_datetime" as timestamp)) as pickup_datetime,
        convert_timezone('America/New_York', 'UTC', cast("tpep_dropoff_datetime" as timestamp)) as dropoff_datetime,
        cast("passenger_count" as int) as passenger_count,
        cast("trip_distance" as float) as trip_distance,
        cast("RatecodeID" as int) as rate_code_id,
        "store_and_fwd_flag" as store_and_fwd_flag,
        cast("PULocationID" as int) as pickup_location_id,
        cast("DOLocationID" as int) as dropoff_location_id,
        cast("payment_type" as int) as payment_type,
        cast("fare_amount" as float) as fare_amount,
        cast("extra" as float) as extra,
        cast("mta_tax" as float) as mta_tax,
        cast("tip_amount" as float) as tip_amount,
        cast("tolls_amount" as float) as tolls_amount,
        cast("improvement_surcharge" as float) as improvement_surcharge,
        cast("total_amount" as float) as total_amount,
        cast("congestion_surcharge" as float) as congestion_surcharge,
        cast("airport_fee" as float) as airport_fee,
        null as ehail_fee,
        null as trip_type,
        cast("cbd_congestion_fee" as float) as cbd_congestion_fee,
        'yellow' as service_type
    from {{ source('RAW', 'YELLOW_TRIPDATA') }}
),

green as (
    select
        cast("VendorID" as int) as vendor_id,
        -- Standardize timezone to UTC
        convert_timezone('America/New_York', 'UTC', cast("lpep_pickup_datetime" as timestamp)) as pickup_datetime,
        convert_timezone('America/New_York', 'UTC', cast("lpep_dropoff_datetime" as timestamp)) as dropoff_datetime,
        cast("passenger_count" as int) as passenger_count,
        cast("trip_distance" as float) as trip_distance,
        cast("RatecodeID" as int) as rate_code_id,
        "store_and_fwd_flag" as store_and_fwd_flag,
        cast("PULocationID" as int) as pickup_location_id,
        cast("DOLocationID" as int) as dropoff_location_id,
        cast("payment_type" as int) as payment_type,
        cast("fare_amount" as float) as fare_amount,
        cast("extra" as float) as extra,
        cast("mta_tax" as float) as mta_tax,
        cast("tip_amount" as float) as tip_amount,
        cast("tolls_amount" as float) as tolls_amount,
        cast("improvement_surcharge" as float) as improvement_surcharge,
        cast("total_amount" as float) as total_amount,
        cast("congestion_surcharge" as float) as congestion_surcharge,
        null as airport_fee,
        cast("ehail_fee" as float) as ehail_fee,
        cast("trip_type" as int) as trip_type,
        cast("cbd_congestion_fee" as float) as cbd_congestion_fee,
        'green' as service_type
    from {{ source('RAW', 'GREEN_TRIPDATA') }}
),

unioned as (
    select * from yellow
    union all
    select * from green
),

cleaned as (
    select
        md5(concat(
            service_type, 
            '|',
            cast(pickup_datetime as string), 
            '|',
            cast(dropoff_datetime as string), 
            '|',
            cast(pickup_location_id as string), 
            '|',
            cast(dropoff_location_id as string),
            '|',
            cast(vendor_id as string),
            '|',
            cast(trip_distance as string),
            '|',
            cast(fare_amount as string),
            '|',
            cast(total_amount as string),
            '|',
            cast(passenger_count as string),
            '|',
            cast(payment_type as string)
        )) as trip_id,
        vendor_id,
        pickup_datetime,
        dropoff_datetime,
        passenger_count,
        trip_distance,
        rate_code_id,
        store_and_fwd_flag,
        pickup_location_id,
        dropoff_location_id,
        payment_type,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        improvement_surcharge,
        total_amount,
        congestion_surcharge,
        airport_fee,
        ehail_fee,
        trip_type,
        cbd_congestion_fee,
        service_type,
        -- Calculated columns for enrichment
        extract(year from pickup_datetime) as pickup_year,
        extract(month from pickup_datetime) as pickup_month,
        extract(dayofweek from pickup_datetime) as pickup_day_of_week,
        extract(hour from pickup_datetime) as pickup_hour,
        datediff(minute, pickup_datetime, dropoff_datetime) as trip_duration_minutes,
        -- Normalize payment_type to readable values (based on official data dictionary)
        case 
            when payment_type = 0 then 'Flex Fare Trip'
            when payment_type = 1 then 'Credit Card'
            when payment_type = 2 then 'Cash'
            when payment_type = 3 then 'No Charge'
            when payment_type = 4 then 'Dispute'
            when payment_type = 5 then 'Unknown'
            when payment_type = 6 then 'Voided Trip'
            else 'Unknown'
        end as payment_type_desc,
        -- Normalize rate_code_id to readable values (based on official data dictionary)
        case 
            when rate_code_id = 1 then 'Standard Rate'
            when rate_code_id = 2 then 'JFK'
            when rate_code_id = 3 then 'Newark'
            when rate_code_id = 4 then 'Nassau or Westchester'
            when rate_code_id = 5 then 'Negotiated Fare'
            when rate_code_id = 6 then 'Group Ride'
            when rate_code_id = 99 then 'Null/Unknown'
            else 'Unknown'
        end as rate_code_desc,
        -- Normalize vendor_id to readable values (based on official data dictionary)
        case 
            when vendor_id = 1 then 'Creative Mobile Technologies, LLC'
            when vendor_id = 2 then 'Curb Mobility, LLC'
            when vendor_id = 6 then 'Myle Technologies Inc'
            when vendor_id = 7 then 'Helix'
            else 'Unknown'
        end as vendor_name,
        -- Normalize trip_type (for green taxis)
        case 
            when trip_type = 1 then 'Street-hail'
            when trip_type = 2 then 'Dispatch'
            when trip_type is null then 'N/A'
            else 'Unknown'
        end as trip_type_desc
    from unioned
    where 
        -- Enhanced data quality filters based on official data dictionaries
        trip_distance >= 0 
        and trip_distance <= 500  -- Remove extreme outliers
        and pickup_datetime is not null
        and dropoff_datetime is not null
        and pickup_datetime < dropoff_datetime
        and datediff(minute, pickup_datetime, dropoff_datetime) between 1 and 1440  -- Between 1 min and 24 hours
        and fare_amount >= 0 
        and fare_amount <= 1000  -- Remove extreme fare outliers
        and total_amount >= 0
        and total_amount <= 1500  -- Remove extreme total outliers
        and passenger_count > 0 
        and passenger_count <= 8  -- Reasonable passenger limit
        and pickup_location_id is not null
        and dropoff_location_id is not null
        and pickup_location_id != dropoff_location_id  -- Remove same pickup/dropoff (likely data errors)
        and rate_code_id in (1, 2, 3, 4, 5, 6, 99)  -- Valid rate codes including 99 for null/unknown
        and payment_type in (0, 1, 2, 3, 4, 5, 6)   -- Valid payment types including 0 for Flex Fare
        and vendor_id in (1, 2, 6, 7)  -- Valid vendors based on official data dictionary
),

enriched as (
    select
        c.*,
        -- Pickup location enrichment
        pu."Zone" as pickup_zone,
        pu."Borough" as pickup_borough,
        pu."service_zone" as pickup_service_zone,
        -- Dropoff location enrichment
        do."Zone" as dropoff_zone,
        do."Borough" as dropoff_borough,
        do."service_zone" as dropoff_service_zone,
        -- Additional calculated fields
        case 
            when pu."Borough" = do."Borough" then 'Intra-Borough'
            when pu."Borough" != do."Borough" then 'Inter-Borough'
            else 'Unknown'
        end as trip_category,
        -- Speed calculation (mph)
        case 
            when c.trip_duration_minutes > 0 
            then round((c.trip_distance / c.trip_duration_minutes) * 60, 2)
            else null
        end as avg_speed_mph,
        -- Time of day categorization
        case 
            when c.pickup_hour between 6 and 11 then 'Morning'
            when c.pickup_hour between 12 and 17 then 'Afternoon'
            when c.pickup_hour between 18 and 21 then 'Evening'
            else 'Night'
        end as time_of_day,
        -- Day type categorization
        case 
            when c.pickup_day_of_week in (1, 7) then 'Weekend'  -- Sunday=1, Saturday=7
            else 'Weekday'
        end as day_type
    from cleaned c
    left join {{ source('RAW', 'ZONES_TRIPDATA') }} pu
        on c.pickup_location_id = pu."LocationID"
    left join {{ source('RAW', 'ZONES_TRIPDATA') }} do
        on c.dropoff_location_id = do."LocationID"
)

select * from enriched

{% if is_incremental() %}
  where pickup_datetime > (select max(pickup_datetime) from {{ this }})
{% endif %}