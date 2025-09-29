{{ config(
    materialized='table'
) }}

with time_spine as (
    select 
        row_number() over (order by null) - 1 as minute_of_day
    from table(generator(rowcount => 1440)) -- 24 hours * 60 minutes
),

time_dimension as (
    select
        -- Surrogate key (corregido: usar la expresión completa en lugar del alias)
        (floor(minute_of_day / 60) * 100) + (minute_of_day % 60) as time_sk,
        
        -- Time components
        floor(minute_of_day / 60) as hour_24,
        minute_of_day % 60 as minute,
        minute_of_day,
        
        -- 12-hour format
        case 
            when floor(minute_of_day / 60) = 0 then 12
            when floor(minute_of_day / 60) <= 12 then floor(minute_of_day / 60)
            else floor(minute_of_day / 60) - 12
        end as hour_12,
        
        case 
            when floor(minute_of_day / 60) < 12 then 'AM'
            else 'PM'
        end as am_pm,
        
        -- Formatted time strings
        lpad(floor(minute_of_day / 60)::text, 2, '0') || ':' || lpad((minute_of_day % 60)::text, 2, '0') as time_24_format,
        
        case 
            when floor(minute_of_day / 60) = 0 then '12:' || lpad((minute_of_day % 60)::text, 2, '0') || ' AM'
            when floor(minute_of_day / 60) < 12 then lpad(floor(minute_of_day / 60)::text, 2, '0') || ':' || lpad((minute_of_day % 60)::text, 2, '0') || ' AM'
            when floor(minute_of_day / 60) = 12 then '12:' || lpad((minute_of_day % 60)::text, 2, '0') || ' PM'
            else lpad((floor(minute_of_day / 60) - 12)::text, 2, '0') || ':' || lpad((minute_of_day % 60)::text, 2, '0') || ' PM'
        end as time_12_format,
        
        -- Business time periods
        case 
            when floor(minute_of_day / 60) between 6 and 11 then 'Morning'
            when floor(minute_of_day / 60) between 12 and 17 then 'Afternoon'  
            when floor(minute_of_day / 60) between 18 and 21 then 'Evening'
            else 'Night'
        end as time_of_day,
        
        case
            when floor(minute_of_day / 60) between 7 and 9 then 'Morning Rush'
            when floor(minute_of_day / 60) between 17 and 19 then 'Evening Rush'
            when floor(minute_of_day / 60) between 10 and 16 then 'Business Hours'
            when floor(minute_of_day / 60) between 20 and 23 then 'Evening'
            else 'Off Peak'
        end as business_period,
        
        -- Hour groupings
        case
            when floor(minute_of_day / 60) between 0 and 5 then 'Early Morning (12-6 AM)'
            when floor(minute_of_day / 60) between 6 and 11 then 'Morning (6-12 PM)'
            when floor(minute_of_day / 60) between 12 and 17 then 'Afternoon (12-6 PM)'
            when floor(minute_of_day / 60) between 18 and 23 then 'Evening (6-12 AM)'
        end as hour_group
        
    from time_spine
)

select * from time_dimension
order by time_sk