{{ config(
    materialized='table'
) }}

with payment_type_dimension as (
    select
        -- Surrogate key
        payment_type_id as payment_type_sk,
        
        -- Natural key
        payment_type_id,
        
        -- Payment type attributes (based on official data dictionary)
        case 
            when payment_type_id = 0 then 'Flex Fare Trip'
            when payment_type_id = 1 then 'Credit Card'
            when payment_type_id = 2 then 'Cash'
            when payment_type_id = 3 then 'No Charge'
            when payment_type_id = 4 then 'Dispute'
            when payment_type_id = 5 then 'Unknown'
            when payment_type_id = 6 then 'Voided Trip'
            else 'Unknown'
        end as payment_type_name,
        
        case 
            when payment_type_id = 0 then 'FLEX'
            when payment_type_id = 1 then 'CARD'
            when payment_type_id = 2 then 'CASH'
            when payment_type_id = 3 then 'FREE'
            when payment_type_id = 4 then 'DISP'
            when payment_type_id = 5 then 'UNK'
            when payment_type_id = 6 then 'VOID'
            else 'UNK'
        end as payment_code,
        
        -- Payment method categories
        case 
            when payment_type_id in (0, 1) then 'Electronic'
            when payment_type_id = 2 then 'Cash'
            when payment_type_id in (3, 6) then 'No Payment'
            when payment_type_id in (4, 5) then 'Exception'
            else 'Unknown'
        end as payment_category,
        
        -- Digital payment flag
        case 
            when payment_type_id in (0, 1) then true
            else false
        end as is_digital_payment,
        
        -- Tips recorded flag (only credit cards typically record tips)
        case 
            when payment_type_id = 1 then true
            else false
        end as tips_recorded,
        
        -- Valid transaction flag
        case 
            when payment_type_id in (0, 1, 2) then true
            when payment_type_id in (3, 4, 5, 6) then false
            else false
        end as is_valid_transaction,
        
        -- Revenue generating flag
        case 
            when payment_type_id in (0, 1, 2) then true
            else false
        end as generates_revenue,
        
        -- Description
        case 
            when payment_type_id = 0 then 'Flexible fare trip with electronic payment'
            when payment_type_id = 1 then 'Payment made with credit or debit card'
            when payment_type_id = 2 then 'Payment made with cash'
            when payment_type_id = 3 then 'No charge trip (promotional, employee, etc.)'
            when payment_type_id = 4 then 'Disputed payment or charge'
            when payment_type_id = 5 then 'Payment method not specified or unknown'
            when payment_type_id = 6 then 'Trip was voided or cancelled'
            else 'Unknown payment method'
        end as payment_description,
        
        -- Processing complexity (for operational insights)
        case 
            when payment_type_id in (0, 1) then 'High' -- Electronic processing required
            when payment_type_id = 2 then 'Low'  -- Simple cash transaction
            when payment_type_id in (3, 6) then 'None' -- No processing needed
            when payment_type_id in (4, 5) then 'Manual' -- Requires manual handling
            else 'Unknown'
        end as processing_complexity,
        
        current_timestamp as created_at,
        current_timestamp as updated_at
        
    from (
        select 0 as payment_type_id
        union all select 1
        union all select 2
        union all select 3
        union all select 4
        union all select 5
        union all select 6
    )
)

select * from payment_type_dimension
order by payment_type_sk