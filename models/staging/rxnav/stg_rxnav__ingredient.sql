-- Grain: one RxNorm ingredient (term type IN). Source for hub_ingredient and sat_ingredient.
-- load_ts = first time the ingredient was seen, so re-runs do not create new satellite rows.

select
    ingredient_rxcui,
    min(ingredient_name)  as ingredient_name,
    min(load_ts)          as load_ts
from {{ ref('stg_rxnav__ingredient_lookup') }}
where ingredient_rxcui is not null
group by ingredient_rxcui
