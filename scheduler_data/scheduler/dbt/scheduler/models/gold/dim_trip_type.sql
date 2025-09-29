{{ config(
    materialized='table'
) }}

with trip_type_dimension as (
    select
        -- Surrogate key
        coalesce(trip_type_id, -1) as trip_type_sk,
        
        -- Natural key
        trip_type_id,
        
        -- Trip type attributes (based on official data dictionary - Green taxi only)
        case 
            when trip_type_id = 1 then 'Street-hail'
            when trip_type_id = 2 then 'Dispatch'
            when trip_type_id is null then 'Not Applicable'
            else 'Unknown'
        end as trip_type_name,
        
        case 
            when trip_type_id = 1 then 'HAIL'
            when trip_type_id = 2 then 'DISP'
            when trip_type_id is null then 'N/A'
            else 'UNK'
        end as trip_type_code,
        
        -- Trip initiation method
        case 
            when trip_type_id = 1 then 'Passenger Hailed'
            when trip_type_id = 2 then 'Company Dispatched'
            when trip_type_id is null then 'Not Applicable (Yellow Taxi)'
            else 'Unknown'
        end as initiation_method,
        
        -- Service model
        case 
            when trip_type_id = 1 then 'On-Demand'
            when trip_type_id = 2 then 'Pre-Arranged'
            when trip_type_id is null then 'Standard Service'
            else 'Unknown'
        end as service_model,
        
        -- Applicable service types
        case 
            when trip_type_id in (1, 2) then 'Green Taxi Only'
            when trip_type_id is null then 'Yellow Taxi (Not Tracked)'
            else 'Unknown'
        end as applicable_service,
        
        -- Description
        case 
            when trip_type_id = 1 then 'Trip initiated by passenger hailing taxi on street'
            when trip_type_id = 2 then 'Trip dispatched by taxi company to driver'
            when trip_type_id is null then 'Trip type not tracked (typical for yellow taxis)'
            else 'Unknown trip type'
        end as trip_description,
        
        -- Planning level
        case 
            when trip_type_id = 1 then 'Spontaneous'
            when trip_type_id = 2 then 'Planned'
            when trip_type_id is null then 'Mixed'
            else 'Unknown'
        end as planning_level,
        
        -- Driver utilization impact
        case 
            when trip_type_id = 1 then 'Cruise for Passengers'
            when trip_type_id = 2 then 'Directed Assignment'
            when trip_type_id is null then 'Mixed Utilization'
            else 'Unknown'
        end as utilization_pattern,
        
        current_timestamp as created_at,
        current_timestamp as updated_at
        
    from (
        select 1 as trip_type_id
        union all select 2
        union all select null
    )
)

select * from trip_type_dimension
order by trip_type_sk