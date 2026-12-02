-- Conformed code dimension for all facts. Some codes have several descriptions in the source;
-- the most frequent one is canonical (see docs/data-profile.md).

with codes as (
    select 'SNOMED-CT' as code_system, encounter_code as code, encounter_description as description
    from {{ ref('stg_synthea__encounters') }}
    union all
    select 'SNOMED-CT', reason_code, reason_description
    from {{ ref('stg_synthea__encounters') }} where reason_code is not null
    union all
    select 'SNOMED-CT', procedure_code, procedure_description
    from {{ ref('stg_synthea__procedures') }}
    union all
    select 'SNOMED-CT', reason_code, reason_description
    from {{ ref('stg_synthea__procedures') }} where reason_code is not null
    union all
    select 'SNOMED-CT', condition_code, condition_description
    from {{ ref('stg_synthea__conditions') }}
    union all
    select 'RxNorm', medication_code, medication_description
    from {{ ref('stg_synthea__medications') }}
    union all
    select 'SNOMED-CT', reason_code, reason_description
    from {{ ref('stg_synthea__medications') }} where reason_code is not null
),

ranked as (
    select
        code_system,
        code,
        description,
        count(*) over (partition by code_system, code) as description_variants,
        row_number() over (
            partition by code_system, code
            order by usage_count desc, description
        )                                              as rn
    from (
        select code_system, code, description, count(*) as usage_count
        from codes
        group by code_system, code, description
    )
)

select
    {{ dbt_utils.generate_surrogate_key(['code_system', 'code']) }} as code_key,
    code_system,
    code,
    description as code_description,
    description_variants
from ranked
where rn = 1