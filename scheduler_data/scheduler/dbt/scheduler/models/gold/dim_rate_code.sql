{{ config(
    materialized='table'
) }}

with rate_code_dimension as (
    select
        -- Surrogate key
        rate_code_id as rate_code_sk,
        
        -- Natural key
        rate_code_id,
        
        -- Rate code attributes (based on official data dictionary)
        case 
            when rate_code_id = 1 then 'Standard Rate'
            when rate_code_id = 2 then 'JFK'
            when rate_code_id = 3 then 'Newark'
            when rate_code_id = 4 then 'Nassau or Westchester'
            when rate_code_id = 5 then 'Negotiated Fare'
            when rate_code_id = 6 then 'Group Ride'
            when rate_code_id = 99 then 'Null/Unknown'
            else 'Unknown'
        end as rate_code_name,
        
        case 
            when rate_code_id = 1 then 'STD'
            when rate_code_id = 2 then 'JFK'
            when rate_code_id = 3 then 'EWR'
            when rate_code_id = 4 then 'NAW'
            when rate_code_id = 5 then 'NEG'
            when rate_code_id = 6 then 'GRP'
            when rate_code_id = 99 then 'UNK'
            else 'UNK'
        end as rate_code_abbreviation,
        
        -- Rate type categories
        case 
            when rate_code_id = 1 then 'Standard'
            when rate_code_id in (2, 3) then 'Airport'
            when rate_code_id = 4 then 'Suburban'
            when rate_code_id in (5, 6) then 'Special'
            when rate_code_id = 99 then 'Unknown'
            else 'Other'
        end as rate_type_category,
        
        -- Fare structure type
        case 
            when rate_code_id = 1 then 'Metered'
            when rate_code_id in (2, 3, 4) then 'Flat Rate'
            when rate_code_id = 5 then 'Negotiated'
            when rate_code_id = 6 then 'Shared'
            when rate_code_id = 99 then 'Unknown'
            else 'Other'
        end as fare_structure,
        
        -- Airport flag
        case 
            when rate_code_id in (2, 3) then true
            else false
        end as is_airport_rate,
        
        -- Premium rate flag
        case 
            when rate_code_id in (2, 3, 4, 5) then true
            else false
        end as is_premium_rate,
        
        -- Valid flag
        case 
            when rate_code_id in (1, 2, 3, 4, 5, 6) then true
            when rate_code_id = 99 then false
            else false
        end as is_valid_rate,
        
        -- Description
        case 
            when rate_code_id = 1 then 'Standard metered fare based on time and distance'
            when rate_code_id = 2 then 'Flat rate to/from John F. Kennedy Airport'
            when rate_code_id = 3 then 'Flat rate to/from Newark Airport'
            when rate_code_id = 4 then 'Flat rate to Nassau County or Westchester County'
            when rate_code_id = 5 then 'Fare negotiated between driver and passenger'
            when rate_code_id = 6 then 'Shared ride with multiple passengers'
            when rate_code_id = 99 then 'Rate code not specified or unknown'
            else 'Unknown rate code'
        end as rate_description,
        
        current_timestamp as created_at,
        current_timestamp as updated_at
        
    from (
        select 1 as rate_code_id
        union all select 2
        union all select 3
        union all select 4
        union all select 5
        union all select 6
        union all select 99
    )
)

select * from rate_code_dimension
order by rate_code_sk