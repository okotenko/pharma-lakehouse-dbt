with organization as (
    select * from {{ ref('stg_synthea__organizations')}}
),

final as (

    select 
        {{dbt_utils.generate_surrogate_key(['organization_id'])}} as organization_key,
        organization_id,
        organization_name,
        address,
        city,
        state,
        zip_code,
        latitude,
        longitude,
        phone,
        revenue,
        utilization
    from organization
)

select * from final
