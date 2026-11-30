with 

source as (

    select * from {{ source('synthea', 'procedures') }}

),

renamed as (

    select
    
        patient                               as patient_id,
        encounter                             as encounter_id,
        code                                  as procedure_code,  -- SNOMED CT
        {{ clean_text('description') }}       as procedure_description,
        cast(`date` as timestamp)             as procedure_at,
        cast(base_cost as decimal(18, 2))     as base_cost,
        reasoncode                            as reason_code,
        {{ clean_text('reasondescription') }} as reason_description,
        _loaded_at

    from source

)

select * from renamed