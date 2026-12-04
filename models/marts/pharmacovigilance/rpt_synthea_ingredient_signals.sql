-- Which ingredients prescribed to Synthea patients have FAERS safety signals?
-- Grain: ingredient x reaction, top 10 signals per ingredient. Long format for BI tools.
-- Ranked by number of cases, not by PRR/ROR: extreme ratios come from rare preferred terms
-- reported in a few multi-drug cases (every co-reported drug gets the same huge PRR).

with exposure as (
    select
        b.ingredient_key,
        count(distinct f.patient_key)  as patients_exposed,
        count(*)                       as medication_orders
    from {{ ref('fct_medication') }} f
    inner join {{ ref('bridge_medication_ingredient') }} b
        on b.medication_code_key = f.medication_code_key
    group by b.ingredient_key
),

signals as (
    select
        *,
        row_number() over (partition by ingredient_key order by n_drug_event desc, ror_ci_lower desc) as signal_rank
    from {{ ref('fct_ingredient_reaction_signal') }}
    where is_signal
)

select
    i.ingredient_key,
    i.ingredient_rxcui,
    i.ingredient_name,
    e.patients_exposed,
    e.medication_orders,
    s.signal_rank,
    r.reaction_pt,
    s.n_drug_event   as faers_cases,
    s.prr,
    s.ror,
    s.ror_ci_lower
from exposure e
inner join {{ ref('dim_ingredient') }} i
    on i.ingredient_key = e.ingredient_key
inner join signals s
    on s.ingredient_key = e.ingredient_key
inner join {{ ref('dim_reaction') }} r
    on r.reaction_key = s.reaction_key
where s.signal_rank <= 10
