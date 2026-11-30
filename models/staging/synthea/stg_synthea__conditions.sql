with 

source as (

    select * from {{ source('synthea', 'conditions') }}

),

renamed as (

    select

        patient                         as patient_id,
        encounter                       as encounter_id,
        code                            as condition_code,  -- SNOMED CT
        {{ clean_text('description') }} as condition_description,
        cast(`start` as date)           as condition_start_date,
        cast(`stop` as date)            as condition_stop_date,
        `stop` is null                  as is_active,
        _loaded_at
        
    from source

)

select * from renamed