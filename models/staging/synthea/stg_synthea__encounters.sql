with source as (
    select * from {{ source('synthea', 'encounters') }}
),

renamed as (
    select
        id                                          as encounter_id,
        patient                                     as patient_id,
        organization                                as organization_id,
        provider                                    as provider_id,
        payer                                       as payer_id,
        lower(encounterclass)                       as encounter_class,
        code                                        as encounter_code,
        {{ clean_text('description') }}             as encounter_description,
        cast(`start` as timestamp)                  as encounter_start_at,
        cast(`stop` as timestamp)                   as encounter_stop_at,
        cast(base_encounter_cost as decimal(18, 2)) as base_encounter_cost,
        cast(total_claim_cost as decimal(18, 2))    as total_claim_cost,
        cast(payer_coverage as decimal(18, 2))      as payer_coverage,
        reasoncode                                  as reason_code,
        {{ clean_text('reasondescription') }}       as reason_description,
        _loaded_at
    from source
)

select * from renamed