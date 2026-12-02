-- Provider, organization and payer are not in the procedures source;
-- they are inherited from the encounter so procedures can be analysed by hospital without joining fct_encounter.

with procedures as (
    select * from {{ ref('stg_synthea__procedures') }}
),

encounters as (
    select encounter_id, provider_id, organization_id, payer_id
    from {{ ref('stg_synthea__encounters') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(
            ['p.patient_id', 'p.encounter_id', 'p.procedure_code', 'p.procedure_at']
        ) }}                                                                        as procedure_key,

        {{ dbt_utils.generate_surrogate_key(['p.patient_id']) }}                    as patient_key,
        {{ dbt_utils.generate_surrogate_key(['p.encounter_id']) }}                  as encounter_key,
        {{ dbt_utils.generate_surrogate_key(['e.provider_id']) }}                   as provider_key,
        {{ dbt_utils.generate_surrogate_key(['e.organization_id']) }}               as organization_key,
        {{ dbt_utils.generate_surrogate_key(['e.payer_id']) }}                      as payer_key,
        {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'p.procedure_code']) }} as procedure_code_key,
        case when p.reason_code is not null
            then {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'p.reason_code']) }}
        end                                                                         as reason_code_key,
        cast(date_format(p.procedure_at, 'yyyyMMdd') as int)                        as procedure_date_key,

        p.procedure_at,
        p.base_cost
    from procedures p
    left join encounters e
        on p.encounter_id = e.encounter_id
)

select * from final