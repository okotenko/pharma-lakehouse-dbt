with 

source as (

    select * from {{ source('synthea', 'organizations') }}

),

renamed as (

    select
        id                              as organization_id,
        {{ clean_name('name') }}        as organization_name,
        address                         as organization_address,
        city,
        state,
        {{ clean_zip('zip') }}          as zip_code,
        cast(lat as double)             as latitude,
        cast(lon as double)             as longitude,
        phone,
        cast(revenue as decimal(18, 2)) as revenue,
        cast(utilization as int)        as utilization,
        _loaded_at

    from source

)

select * from renamed