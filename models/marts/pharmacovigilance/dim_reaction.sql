-- Grain: one MedDRA preferred term as reported in FAERS (upper-cased business key).

select
    {{ dbt_utils.generate_surrogate_key(['reaction_bk']) }}  as reaction_key,
    reaction_bk                                              as reaction_pt
from {{ ref('hub_reaction') }}
