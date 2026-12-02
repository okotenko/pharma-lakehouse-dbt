with patients as (
    select * from {{ ref('stg_synthea__patients') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['patient_id']) }} as patient_key,
        patient_id,
        first_name,
        last_name,
        gender,
        race,
        ethnicity,
        marital_status,
        birth_date,
        death_date,
        death_date is not null                                 as is_deceased,
        floor(months_between(
            coalesce(death_date, date '{{ var("synthea_snapshot_date") }}'),
            birth_date
        ) / 12)                                                as age,
        city,
        county,
        state,
        zip_code
    from patients
)

select
    *,
    case
        when age < 18 then '0-17'
        when age < 40 then '18-39'
        when age < 65 then '40-64'
        else '65+'
    end as age_group
from final