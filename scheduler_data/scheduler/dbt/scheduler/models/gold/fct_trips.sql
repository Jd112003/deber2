{{ config(
    materialized='table',
    indexes=[
        {'columns': ['pickup_date_sk'], 'type': 'btree'},
        {'columns': ['dropoff_date_sk'], 'type': 'btree'},
        {'columns': ['pickup_time_sk'], 'type': 'btree'},
        {'columns': ['pickup_zone_sk'], 'type': 'btree'},
        {'columns': ['dropoff_zone_sk'], 'type': 'btree'},
        {'columns': ['vendor_sk'], 'type': 'btree'},
        {'columns': ['service_type_sk'], 'type': 'btree'}
    ]
) }}

with trips_with_keys as (
    select
        -- Natural keys
        t.trip_id,
        
        -- Dimension foreign keys
        coalesce(dd_pickup.date_sk, -1) as pickup_date_sk,
        coalesce(dd_dropoff.date_sk, -1) as dropoff_date_sk,
        coalesce(dt_pickup.time_sk, -1) as pickup_time_sk,
        coalesce(dt_dropoff.time_sk, -1) as dropoff_time_sk,
        coalesce(dz_pickup.zone_sk, -1) as pickup_zone_sk,
        coalesce(dz_dropoff.zone_sk, -1) as dropoff_zone_sk,
        coalesce(dv.vendor_sk, -1) as vendor_sk,
        coalesce(dp.payment_type_sk, -1) as payment_type_sk,
        coalesce(dr.rate_code_sk, -1) as rate_code_sk,
        coalesce(ds.service_type_sk, -1) as service_type_sk,
        coalesce(dtt.trip_type_sk, -1) as trip_type_sk,
        
        -- Measures (additive)
        t.passenger_count,
        t.trip_distance,
        t.trip_duration_minutes,
        t.fare_amount,
        t.extra,
        t.mta_tax,
        t.tip_amount,
        t.tolls_amount,
        t.improvement_surcharge,
        t.total_amount,
        t.congestion_surcharge,
        t.airport_fee,
        t.ehail_fee,
        t.cbd_congestion_fee,
        
        -- Semi-additive measures
        case when t.avg_speed_mph > 0 then t.avg_speed_mph else null end as avg_speed_mph,
        
        -- Non-additive measures (flags for aggregation)
        case when t.trip_category = 'Intra-Borough' then 1 else 0 end as is_intra_borough_flag,
        case when t.trip_category = 'Inter-Borough' then 1 else 0 end as is_inter_borough_flag,
        case when t.day_type = 'Weekend' then 1 else 0 end as is_weekend_flag,
        case when t.time_of_day = 'Morning' then 1 else 0 end as is_morning_flag,
        case when t.time_of_day = 'Afternoon' then 1 else 0 end as is_afternoon_flag,
        case when t.time_of_day = 'Evening' then 1 else 0 end as is_evening_flag,
        case when t.time_of_day = 'Night' then 1 else 0 end as is_night_flag,
        
        -- Audit fields
        t.pickup_datetime as pickup_datetime_utc,
        t.dropoff_datetime as dropoff_datetime_utc,
        current_timestamp() as record_created_at
        
    from {{ source('silver', 'stg_trips') }} t
    
    -- Join with date dimension for pickup date
    left join {{ ref('dim_date') }} dd_pickup
        on date(t.pickup_datetime) = dd_pickup.date_actual
    
    -- Join with date dimension for dropoff date  
    left join {{ ref('dim_date') }} dd_dropoff
        on date(t.dropoff_datetime) = dd_dropoff.date_actual
    
    -- Join with time dimension for pickup time
    left join {{ ref('dim_time') }} dt_pickup
        on extract(hour from t.pickup_datetime) = dt_pickup.hour_24
        and extract(minute from t.pickup_datetime) = dt_pickup.minute
    
    -- Join with time dimension for dropoff time
    left join {{ ref('dim_time') }} dt_dropoff
        on extract(hour from t.dropoff_datetime) = dt_dropoff.hour_24
        and extract(minute from t.dropoff_datetime) = dt_dropoff.minute
    
    -- Join with zone dimensions
    left join {{ ref('dim_zone') }} dz_pickup
        on t.pickup_location_id = dz_pickup.location_id
    
    left join {{ ref('dim_zone') }} dz_dropoff
        on t.dropoff_location_id = dz_dropoff.location_id
    
    -- Join with vendor dimension
    left join {{ ref('dim_vendor') }} dv
        on t.vendor_id = dv.vendor_id
    
    -- Join with payment type dimension
    left join {{ ref('dim_payment_type') }} dp
        on t.payment_type = dp.payment_type_id
    
    -- Join with rate code dimension
    left join {{ ref('dim_rate_code') }} dr
        on t.rate_code_id = dr.rate_code_id
    
    -- Join with service type dimension - CORREGIDO: usar SERVICE_TYPE no service_type_code
    left join {{ ref('dim_service_type') }} ds
        on t.service_type = ds.service_type
    
    -- Join with trip type dimension - CORREGIDO: usar TRIP_TYPE_ID no trip_type_code
    left join {{ ref('dim_trip_type') }} dtt
        on coalesce(t.trip_type, -1) = coalesce(dtt.trip_type_id, -1)
)

select * from trips_with_keys