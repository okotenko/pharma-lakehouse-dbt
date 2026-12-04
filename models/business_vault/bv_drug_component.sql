-- Soft rule (ADR-0009): split each FAERS drug_bk into ingredient components (FAERS separator '\')
-- and map every component to RxNorm ingredients. Unmapped components are kept for the match rate.
-- Grain: drug_bk x component x ingredient (a brand name can resolve to several ingredients).

{{ config(materialized='view') }}

with drug as (
    select drug_bk
    from {{ ref('hub_drug') }}
),

component as (
    select distinct drug_bk, trim(c) as component_name
    from (
        select drug_bk, explode(split(replace(drug_bk, char(92), '|'), '[|]')) as c
        from drug
    )
    where trim(c) <> ''
),

lookup as (
    select *
    from {{ ref('stg_rxnav__ingredient_lookup') }}
    where lookup_type = 'name'
)

select
    c.drug_bk,
    c.component_name,
    coalesce(l.match_method, 'not_queried')  as match_method,   -- not_queried: below min_reports in ingestion
    l.matched_rxcui,
    l.matched_tty,
    l.approx_score,
    l.ingredient_rxcui,
    l.ingredient_name,
    l.ingredient_rxcui is not null           as is_mapped,
    l.load_ts
from component c
left join lookup l
    on l.lookup_value = c.component_name
