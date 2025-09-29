{{ config(
    materialized='table'
) }}

with vendor_dimension as (
    select
        -- Surrogate key
        vendor_id as vendor_sk,
        
        -- Natural key
        vendor_id,
        
        -- Vendor attributes (based on official data dictionary)
        case 
            when vendor_id = 1 then 'Creative Mobile Technologies, LLC'
            when vendor_id = 2 then 'Curb Mobility, LLC'
            when vendor_id = 6 then 'Myle Technologies Inc'
            when vendor_id = 7 then 'Helix'
            else 'Unknown'
        end as vendor_name,
        
        case 
            when vendor_id = 1 then 'CMT'
            when vendor_id = 2 then 'Curb'
            when vendor_id = 6 then 'Myle'
            when vendor_id = 7 then 'Helix'
            else 'UNK'
        end as vendor_code,
        
        -- Technology provider type
        case 
            when vendor_id in (1, 2) then 'Primary Provider'
            when vendor_id in (6, 7) then 'Secondary Provider'
            else 'Unknown'
        end as provider_tier,
        
        -- Active status (based on common usage)
        case 
            when vendor_id in (1, 2) then true
            else false
        end as is_active_vendor,
        
        current_timestamp as created_at,
        current_timestamp as updated_at
        
    from (
        select 1 as vendor_id
        union all select 2
        union all select 6
        union all select 7
    )
)

select * from vendor_dimension
order by vendor_sk