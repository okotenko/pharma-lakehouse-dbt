-- PII (ssn, drivers, passport, address) intentionally excluded (GDPR-by-design)

with source as (
    select * from {{ source('synthea', 'patients') }}
),

renamed as (
    select
        id                                          as patient_id,
        cast(birthdate as date)                     as birth_date,
        cast(deathdate as date)                     as death_date,
        {{ clean_name('prefix') }}                  as name_prefix,
        {{ clean_name('`first`') }}                 as first_name,
        {{ clean_name('`last`') }}                  as last_name,
        {{ clean_name('maiden') }}                  as maiden_name,
        marital                                     as marital_status,
        race,
        ethnicity,
        gender,
        {{ clean_text('birthplace') }}              as birthplace,
        city,
        county,
        state,
        lpad(zip, 5, '0')                           as zip_code,
        round(cast(lat as double), 2)               as latitude,
        round(cast(lon as double), 2)               as longitude,
        cast(healthcare_expenses as decimal(18, 2)) as healthcare_expenses,
        cast(healthcare_coverage as decimal(18, 2)) as healthcare_coverage,
        _loaded_at
    from source
)

select * from renamed