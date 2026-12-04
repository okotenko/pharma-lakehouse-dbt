-- Grain: one RxNorm ingredient. Conformed between FAERS (via business vault) and Synthea (via bridge).

with hub as (
    select * from {{ ref('hub_ingredient') }}
),

sat as (
    select hk_ingredient_h, ingredient_name
    from {{ ref('sat_ingredient') }}
    where is_current
),

in_faers as (
    select distinct hk_ingredient_h
    from {{ ref('link_drug_ingredient') }}
),

in_synthea as (
    select distinct ingredient_rxcui
    from {{ ref('stg_rxnav__ingredient_lookup') }}
    where lookup_type = 'rxcui'
      and ingredient_rxcui is not null
)

select
    {{ dbt_utils.generate_surrogate_key(['h.ingredient_rxcui']) }}  as ingredient_key,
    h.ingredient_rxcui,
    s.ingredient_name,
    f.hk_ingredient_h is not null                                    as is_in_faers,
    sy.ingredient_rxcui is not null                                  as is_in_synthea
from hub h
left join sat s
    on s.hk_ingredient_h = h.hk_ingredient_h
left join in_faers f
    on f.hk_ingredient_h = h.hk_ingredient_h
left join in_synthea sy
    on sy.ingredient_rxcui = h.ingredient_rxcui
