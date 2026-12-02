-- Dimension keys are derived with the same hash as in the dimensions (no lookups needed).
-- Integrity is guaranteed by relationships tests in _clinical__models.yml.

with encounters as (
    select * from {{ ref('stg_synthea__encounters') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['encounter_id']) }}                 as encounter_key,
        encounter_id,

        {{ dbt_utils.generate_surrogate_key(['patient_id']) }}                   as patient_key,
        {{ dbt_utils.generate_surrogate_key(['provider_id']) }}                  as provider_key,
        {{ dbt_utils.generate_surrogate_key(['organization_id']) }}              as organization_key,
        {{ dbt_utils.generate_surrogate_key(['payer_id']) }}                     as payer_key,
        {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'encounter_code']) }} as encounter_code_key,
        case when reason_code is not null
            then {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'reason_code']) }}
        end                                                                      as reason_code_key,
        cast(date_format(encounter_start_at, 'yyyyMMdd') as int)                 as start_date_key,

        encounter_class,
        encounter_start_at,
        encounter_stop_at,
        timestampdiff(MINUTE, encounter_start_at, encounter_stop_at)             as duration_minutes,

        base_encounter_cost,
        total_claim_cost,
        payer_coverage,
        total_claim_cost - payer_coverage                                        as patient_cost
    from encounters
)

select * from final