{{ config(
    materialized='table'
) }}

with zones_enhanced as (
    select
        -- Surrogate key
        row_number() over (order by "LocationID") as zone_sk,
        
        -- Natural key
        "LocationID" as location_id,
        
        -- Zone attributes
        coalesce("Zone", 'Unknown Zone') as zone_name,
        coalesce("Borough", 'Unknown Borough') as borough,
        coalesce("service_zone", 'Unknown Service Zone') as service_zone,
        
        -- Business classifications
        case 
            when "service_zone" = 'Yellow Zone' then 'Yellow Taxi Service Area'
            when "service_zone" = 'Boro Zone' then 'Borough Taxi Service Area'
            when "service_zone" = 'EWR' then 'Newark Airport'
            when "service_zone" = 'Airports' then 'Airport Zone'
            when "service_zone" is null then 'Unclassified'
            else "service_zone"
        end as service_zone_description,
        
        -- Airport flags
        case 
            when upper("Zone") like '%AIRPORT%' or upper("Zone") like '%JFK%' or upper("Zone") like '%LAGUARDIA%' 
                 or upper("Zone") like '%NEWARK%' or "service_zone" in ('EWR', 'Airports') then true
            else false
        end as is_airport,
        
        case
            when upper("Zone") like '%JFK%' then 'JFK'
            when upper("Zone") like '%LAGUARDIA%' then 'LaGuardia' 
            when upper("Zone") like '%NEWARK%' or "service_zone" = 'EWR' then 'Newark'
            when "service_zone" = 'Airports' then 'Other Airport'
            else null
        end as airport_name,
        
        -- Manhattan zones flag
        case when "Borough" = 'Manhattan' then true else false end as is_manhattan,
        
        -- Tourism/Business districts (you can expand this based on domain knowledge)
        case 
            when upper("Zone") like '%TIMES SQUARE%' or upper("Zone") like '%MIDTOWN%' 
                 or upper("Zone") like '%FINANCIAL%' or upper("Zone") like '%WALL STREET%' then 'Business/Tourism'
            when upper("Zone") like '%CENTRAL PARK%' or upper("Zone") like '%BATTERY PARK%' then 'Recreation'
            else 'Residential/Mixed'
        end as zone_type,
        
        current_timestamp() as record_created_at,
        current_timestamp() as record_updated_at
        
    from {{ source('RAW', 'ZONES_TRIPDATA') }}
),

-- Add unknown record for missing lookups
unknown_zone as (
    select
        -1 as zone_sk,
        -1 as location_id,
        'Unknown Zone' as zone_name,
        'Unknown Borough' as borough,
        'Unknown Service Zone' as service_zone,
        'Unknown Service Zone' as service_zone_description,
        false as is_airport,
        null as airport_name,
        false as is_manhattan,
        'Unknown' as zone_type,
        current_timestamp() as record_created_at,
        current_timestamp() as record_updated_at
)

select * from zones_enhanced
union all
select * from unknown_zone
order by zone_sk