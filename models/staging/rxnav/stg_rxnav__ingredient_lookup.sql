-- Grain: lookup value x RxNorm ingredient. Only the latest lookup per value is kept (re-runs with refresh = true).

with source as (
    select * from {{ source('rxnav', 'ingredient_lookup') }}
),

latest as (
    select *
    from source
    qualify _loaded_at = max(_loaded_at) over (partition by lookup_type, lookup_value)
)

select
    lookup_type,
    lookup_value,
    faers_reports,
    match_method,
    matched_rxcui,
    matched_tty,
    approx_score,
    ingredient_rxcui,
    lower(trim(ingredient_name))   as ingredient_name,
    cast(_loaded_at as timestamp)  as load_ts
from latest
