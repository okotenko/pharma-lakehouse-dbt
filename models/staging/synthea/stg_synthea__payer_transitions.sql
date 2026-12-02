with 

source as (

    select * from {{ source('synthea', 'payer_transitions') }}

),

renamed as (

    select

        patient                                         as patient_id,
        payer                                           as payer_id,
        ownership,
        cast(start_year as int)                         as start_year,
        cast(end_year as int)                           as end_year,
        make_date(cast(start_year as int), 1, 1)        as valid_from,
        make_date(cast(end_year as int), 12, 31)        as valid_to,
        _loaded_at
        
    from source

)

select * from renamed