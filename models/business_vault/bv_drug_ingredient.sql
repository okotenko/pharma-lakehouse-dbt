-- Mapped drug -> ingredient pairs, source for link_drug_ingredient.
-- If several components lead to the same ingredient, the exact match wins over the approximate one.

{{ config(materialized='view') }}

select
    drug_bk,
    ingredient_rxcui,
    component_name,
    match_method,
    matched_rxcui,
    matched_tty,
    approx_score,
    load_ts
from {{ ref('bv_drug_component') }}
where is_mapped
qualify row_number() over (
    partition by drug_bk, ingredient_rxcui
    order by case match_method when 'exact' then 0 else 1 end, component_name
) = 1
