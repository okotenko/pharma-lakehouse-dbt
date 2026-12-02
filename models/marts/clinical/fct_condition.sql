-- Duration of active conditions is measured up to the Synthea snapshot date, not current_date().

with conditions as (
    select * from {{ ref('stg_synthea__conditions') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(
            ['patient_id', 'encounter_id', 'condition_code']
        ) }}                                                                        as condition_key,

        {{ dbt_utils.generate_surrogate_key(['patient_id']) }}                      as patient_key,
        {{ dbt_utils.generate_surrogate_key(['encounter_id']) }}                    as encounter_key,
        {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'condition_code']) }}   as condition_code_key,
        cast(date_format(condition_start_date, 'yyyyMMdd') as int)                  as start_date_key,
        case when condition_stop_date is not null
            then cast(date_format(condition_stop_date, 'yyyyMMdd') as int)
        end                                                                         as stop_date_key,

        condition_start_date,
        condition_stop_date,
        is_active,
        datediff(
            coalesce(condition_stop_date, date '{{ var("synthea_snapshot_date") }}'),
            condition_start_date
        )                                                                           as duration_days
    from conditions
)

select * from final