with 

source as (

    select * from {{ source('synthea', 'medications') }}

),

renamed as (

    select
    
        patient                               as patient_id,
        encounter                             as encounter_id,
        payer                                 as payer_id,
        code                                  as medication_code,  -- RxNorm
        {{ clean_text('description') }}       as medication_description,
        cast(`start` as timestamp)            as medication_start_at,
        cast(`stop` as timestamp)             as medication_stop_at,
        cast(base_cost as decimal(18, 2))     as base_cost,
        cast(payer_coverage as decimal(18, 2)) as payer_coverage,
        cast(dispenses as int)                as dispenses,
        cast(totalcost as decimal(18, 2))     as total_cost,
        reasoncode                            as reason_code,
        {{ clean_text('reasondescription') }} as reason_description,
        _loaded_at

    from source

)

select * from renamed