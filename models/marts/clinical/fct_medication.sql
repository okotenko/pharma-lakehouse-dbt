-- Grain: one medication order = patient x encounter x medication x start.
-- Source splits 315 orders into two rows (first dispense + continuation, different stop/cost);
-- they are aggregated here. An order is ongoing if any of its rows has no stop date.

with medications as (
    select * from {{ ref('stg_synthea__medications') }}
),

orders as (
    select
        patient_id,
        encounter_id,
        payer_id,
        medication_code,
        medication_start_at,
        case
            when count(medication_stop_at) < count(*) then null
            else max(medication_stop_at)
        end                     as medication_stop_at,
        max(reason_code)        as reason_code,
        sum(dispenses)          as dispenses,
        sum(total_cost)         as total_cost,
        sum(payer_coverage)     as payer_coverage,
        count(*)                as source_rows
    from medications
    group by patient_id, encounter_id, payer_id, medication_code, medication_start_at
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(
            ['patient_id', 'encounter_id', 'medication_code', 'medication_start_at']
        ) }}                                                                       as medication_order_key,

        {{ dbt_utils.generate_surrogate_key(['patient_id']) }}                     as patient_key,
        {{ dbt_utils.generate_surrogate_key(['encounter_id']) }}                   as encounter_key,
        {{ dbt_utils.generate_surrogate_key(['payer_id']) }}                       as payer_key,
        {{ dbt_utils.generate_surrogate_key(["'RxNorm'", 'medication_code']) }}    as medication_code_key,
        case when reason_code is not null
            then {{ dbt_utils.generate_surrogate_key(["'SNOMED-CT'", 'reason_code']) }}
        end                                                                        as reason_code_key,
        cast(date_format(medication_start_at, 'yyyyMMdd') as int)                  as start_date_key,

        medication_start_at,
        medication_stop_at,
        medication_stop_at is null                                                 as is_ongoing,

        dispenses,
        total_cost,
        payer_coverage,
        total_cost - payer_coverage                                                as patient_cost,
        total_cost / nullif(dispenses, 0)                                          as avg_cost_per_dispense,
        source_rows
    from orders
)

select * from final