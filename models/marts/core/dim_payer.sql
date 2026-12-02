-- Synthea pre-aggregated metrics (amount_covered, covered_encounters, ...) are excluded:
-- measures are calculated from facts, not stored in dimensions

with payers as (
    select * from {{ ref('stg_synthea__payers')}}
),

final as (
    select 
        {{dbt_utils.generate_surrogate_key(['payer_id'])}} as payer_key,
        payer_id,
        payer_name,
        is_uninsured,
        address,
        city,
        state_headquartered,
        zip_code,
        phone

    from payers

)

select * from final