with 

source as (

    select * from {{ source('synthea', 'payers') }}

),

renamed as (

    select
        id                                       as payer_id,
        name                                     as payer_name,
        name = 'NO_INSURANCE'                    as is_uninsured,
        address,
        city,
        state_headquartered,
        {{ clean_zip('zip') }}                     as zip_code,
        phone,
        cast(amount_covered as decimal(18, 2))   as amount_covered,
        cast(amount_uncovered as decimal(18, 2)) as amount_uncovered,
        cast(revenue as decimal(18, 2))          as revenue,
        cast(covered_encounters as int)          as covered_encounters,
        cast(uncovered_encounters as int)        as uncovered_encounters,
        cast(covered_medications as int)         as covered_medications,
        cast(uncovered_medications as int)       as uncovered_medications,
        cast(covered_procedures as int)          as covered_procedures,
        cast(uncovered_procedures as int)        as uncovered_procedures,
        cast(covered_immunizations as int)       as covered_immunizations,
        cast(uncovered_immunizations as int)     as uncovered_immunizations,
        cast(unique_customers as int)            as unique_customers,
        cast(qols_avg as double)                 as qols_avg,
        cast(member_months as int)               as member_months,
        _loaded_at
    from source

)

select * from renamed