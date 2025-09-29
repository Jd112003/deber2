{{ config(
    materialized='table'
) }}

with date_spine as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2009-01-01' as date)",
        end_date="cast('2030-12-31' as date)"
    ) }}
),

date_dimension as (
    select
        -- Surrogate key
        to_number(to_char(date_day, 'YYYYMMDD')) as date_sk,
        
        -- Natural key
        date_day as date_actual,
        
        -- Year attributes
        extract(year from date_day) as year_actual,
        'Y' || extract(year from date_day) as year_name,
        
        -- Quarter attributes
        extract(quarter from date_day) as quarter_actual,
        'Q' || extract(quarter from date_day) || '-' || extract(year from date_day) as quarter_name,
        
        -- Month attributes
        extract(month from date_day) as month_actual,
        to_char(date_day, 'MMMM') as month_name,
        to_char(date_day, 'MON') as month_abbrev,
        'M' || lpad(extract(month from date_day)::text, 2, '0') || '-' || extract(year from date_day) as month_year,
        
        -- Week attributes
        extract(week from date_day) as week_of_year,
        extract(dayofweek from date_day) as day_of_week,
        case extract(dayofweek from date_day)
            when 1 then 'Sunday'
            when 2 then 'Monday'
            when 3 then 'Tuesday'
            when 4 then 'Wednesday'
            when 5 then 'Thursday'
            when 6 then 'Friday'
            when 7 then 'Saturday'
        end as day_name,
        case extract(dayofweek from date_day)
            when 1 then 'Sun'
            when 2 then 'Mon'
            when 3 then 'Tue'
            when 4 then 'Wed'
            when 5 then 'Thu'
            when 6 then 'Fri'
            when 7 then 'Sat'
        end as day_abbrev,
        
        -- Day attributes
        extract(day from date_day) as day_of_month,
        extract(dayofyear from date_day) as day_of_year,
        
        -- Business logic flags
        case 
            when extract(dayofweek from date_day) in (1, 7) then 'Weekend'
            else 'Weekday'
        end as day_type,
        
        case 
            when extract(dayofweek from date_day) in (1, 7) then false
            else true
        end as is_weekday,
        
        -- Holiday flags (basic US holidays)
        case 
            when extract(month from date_day) = 1 and extract(day from date_day) = 1 then 'New Year Day'
            when extract(month from date_day) = 7 and extract(day from date_day) = 4 then 'Independence Day'
            when extract(month from date_day) = 12 and extract(day from date_day) = 25 then 'Christmas Day'
            else null
        end as holiday_name,
        
        case 
            when extract(month from date_day) = 1 and extract(day from date_day) = 1 then true
            when extract(month from date_day) = 7 and extract(day from date_day) = 4 then true
            when extract(month from date_day) = 12 and extract(day from date_day) = 25 then true
            else false
        end as is_holiday
        
    from date_spine
)

select * from date_dimension
order by date_sk