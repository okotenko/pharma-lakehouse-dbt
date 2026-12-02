-- SCD Type 2: insurance coverage history per patient.
-- History already exists in the source (payer_transitions: no overlaps, no gaps),
-- so it is modelled directly instead of with dbt snapshots, which capture changes over time.

with transitions as (
    select * from {{ ref('stg_synthea__payer_transitions') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['patient_id', 'valid_from']) }} as patient_payer_key,
        {{ dbt_utils.generate_surrogate_key(['patient_id']) }}               as patient_key,
        {{ dbt_utils.generate_surrogate_key(['payer_id']) }}                 as payer_key,
        patient_id,
        payer_id,
        ownership,
        valid_from,
        valid_to,
        row_number() over (
            partition by patient_id
            order by valid_from desc
        ) = 1                                                               as is_current
    from transitions
)

select * from final