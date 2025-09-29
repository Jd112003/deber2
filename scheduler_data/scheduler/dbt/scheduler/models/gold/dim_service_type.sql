{{ config(
    materialized='table'
) }}

with service_type_dimension as (
    select
        -- Surrogate key
        row_number() over (order by service_type) as service_type_sk,
        
        -- Natural key
        service_type,
        
        -- Service type attributes
        case 
            when service_type = 'yellow' then 'Yellow Taxi'
            when service_type = 'green' then 'Green Taxi'
            else 'Unknown'
        end as service_type_name,
        
        case 
            when service_type = 'yellow' then 'Yellow Medallion Taxi'
            when service_type = 'green' then 'Street Hail Livery (Green Taxi)'
            else 'Unknown Service Type'
        end as service_type_full_name,
        
        -- Operating characteristics
        case 
            when service_type = 'yellow' then 'Manhattan, Airports'
            when service_type = 'green' then 'Outer Boroughs, Upper Manhattan'
            else 'Unknown'
        end as primary_service_area,
        
        case 
            when service_type = 'yellow' then 'Street Hail'
            when service_type = 'green' then 'Street Hail + Dispatch'
            else 'Unknown'
        end as service_method,
        
        -- Regulatory attributes
        case 
            when service_type = 'yellow' then 'Medallion Required'
            when service_type = 'green' then 'SHL Permit Required'
            else 'Unknown'
        end as regulatory_requirement,
        
        -- Fare structure
        case 
            when service_type = 'yellow' then 'Metered + Airport Flat Rates'
            when service_type = 'green' then 'Metered + Outer Borough Rates'
            else 'Unknown'
        end as fare_structure,
        
        -- Color coding
        case 
            when service_type = 'yellow' then '#FFFF00'
            when service_type = 'green' then '#00FF00'
            else '#CCCCCC'
        end as color_hex,
        
        -- Historical context
        case 
            when service_type = 'yellow' then 'Traditional NYC taxi service since 1960s'
            when service_type = 'green' then 'Introduced in 2013 for outer borough service'
            else 'Unknown'
        end as historical_note,
        
        -- Service availability
        case 
            when service_type = 'yellow' then 'Manhattan south of 96th St, Airports'
            when service_type = 'green' then 'Manhattan north of 96th St, Outer Boroughs'
            else 'Unknown'
        end as service_zone_description,
        
        -- Peak operating hours
        case 
            when service_type = 'yellow' then '24/7 with peak business hours'
            when service_type = 'green' then '24/7 with emphasis on outer borough commuting'
            else 'Unknown'
        end as operating_hours,
        
        current_timestamp as created_at,
        current_timestamp as updated_at
        
    from (
        select 'yellow' as service_type
        union all select 'green'
    )
)

select * from service_type_dimension
order by service_type_sk