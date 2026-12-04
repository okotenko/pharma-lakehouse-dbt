-- Bridge: Synthea RxNorm medication code (SCD/SBD) -> RxNorm ingredients. Many-to-many for combination products.
-- medication_code_key uses the same hash as fct_medication / dim_code.

select
    {{ dbt_utils.generate_surrogate_key(["'RxNorm'", 'lookup_value']) }}  as medication_code_key,
    {{ dbt_utils.generate_surrogate_key(['ingredient_rxcui']) }}          as ingredient_key,
    lookup_value                                                          as medication_code,
    ingredient_rxcui
from {{ ref('stg_rxnav__ingredient_lookup') }}
where lookup_type = 'rxcui'
  and ingredient_rxcui is not null
