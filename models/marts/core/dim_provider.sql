with providers as (
    select * from {{ref('stg_synthea__providers')}}
),

organizations as (
    select * from {{ref('stg_synthea__organizations')}}
),

final as (

    select 
        {{ dbt_utils.generate_surrogate_key(['p.provider_id'])}} as provider_key,
        p.provider_id,
        p.organization_id,
        p.provider_name,
        p.gender,
        p.specialty,
        p.address,
        p.city,
        p.state,
        p.zip_code,
        p.latitude,
        p.longitude,
        p.utilization,
        o.organization_name,
        o.city as organization_city
    from providers p
        left join organizations o 
            on p.organization_id = o.organization_id

)

select * from final