with 

source as (

    select * from {{ source('synthea', 'providers') }}

),

renamed as (

    select
        id                              as provider_id,
        organization                    as organization_id,
        {{ clean_name('name') }}        as provider_name,
        gender,
        {{ clean_text('speciality') }}  as specialty,
        address,
        city,
        state,
        {{ clean_zip('zip') }}            as zip_code,
        cast(lat as double)             as latitude,
        cast(lon as double)             as longitude,
        cast(utilization as int)        as utilization,
        _loaded_at

    from source

)

select * from renamed