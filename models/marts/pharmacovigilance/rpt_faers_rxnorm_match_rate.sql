-- RxNorm mapping quality (ADR-0009): share of FAERS drug lines whose drug name maps to RxNorm ingredients.
-- Grain: mapping status x approximate flag.

with drug_status as (
    select
        drug_bk,
        case
            when bool_and(is_mapped)                       then 'mapped'
            when bool_or(is_mapped)                        then 'partially_mapped'
            when bool_and(match_method = 'not_queried')    then 'not_queried'
            else 'not_mapped'
        end                                                as mapping_status,
        bool_or(match_method = 'approximate')              as uses_approximate
    from {{ ref('bv_drug_component') }}
    group by drug_bk
),

drug_lines as (
    select h.drug_bk, count(*) as drug_lines
    from {{ ref('link_faers_case_drug') }} l
    inner join {{ ref('hub_drug') }} h
        on h.hk_drug_h = l.hk_drug_h
    group by h.drug_bk
),

agg as (
    select
        s.mapping_status,
        s.uses_approximate,
        count(*)                       as drug_names,
        sum(coalesce(d.drug_lines, 0)) as drug_lines
    from drug_status s
    left join drug_lines d
        on d.drug_bk = s.drug_bk
    group by s.mapping_status, s.uses_approximate
)

select
    *,
    round(100.0 * drug_lines / sum(drug_lines) over (), 2)  as pct_drug_lines
from agg
