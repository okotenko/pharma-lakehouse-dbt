-- Grain: RxNorm ingredient x MedDRA preferred term (ADR-0010).
-- Disproportionality over FAERS cases with at least one mapped suspect drug and one reaction:
--                  reaction    other reactions
--   ingredient        a              b
--   other drugs       c              d
-- PRR = (a/(a+b)) / (c/(c+d)), ROR = (a*d)/(b*c); signal (Evans 2001): a >= 3, PRR >= 2, chi-square >= 4.

with case_drug as (
    select l.hk_faers_case_h, l.hk_drug_h
    from {{ ref('link_faers_case_drug') }} l
    inner join {{ ref('sat_faers_case_drug') }} s
        on s.hk_faers_case_drug_l = l.hk_faers_case_drug_l
       and s.is_current
    where s.drug_role in ('{{ var("pv_suspect_roles") | join("', '") }}')
),

drug_ingredient as (
    select l.hk_drug_h, l.hk_ingredient_h
    from {{ ref('link_drug_ingredient') }} l
    inner join {{ ref('sat_drug_ingredient') }} s
        on s.hk_drug_ingredient_l = l.hk_drug_ingredient_l
       and s.is_current
    {% if not var('pv_include_approximate_matches') -%}
    where s.match_method = 'exact'
    {%- endif %}
),

case_ingredient as (
    select distinct cd.hk_faers_case_h, di.hk_ingredient_h
    from case_drug cd
    inner join drug_ingredient di
        on di.hk_drug_h = cd.hk_drug_h
),

case_reaction as (
    select distinct hk_faers_case_h, hk_reaction_h
    from {{ ref('link_faers_case_reaction') }}
),

universe as (
    select hk_faers_case_h from case_ingredient
    intersect
    select hk_faers_case_h from case_reaction
),

ci as (
    select * from case_ingredient
    where hk_faers_case_h in (select hk_faers_case_h from universe)
),

cr as (
    select * from case_reaction
    where hk_faers_case_h in (select hk_faers_case_h from universe)
),

totals as (
    select count(*) as n_total from universe
),

drug_totals as (
    select hk_ingredient_h, count(*) as n_drug
    from ci
    group by hk_ingredient_h
),

event_totals as (
    select hk_reaction_h, count(*) as n_event
    from cr
    group by hk_reaction_h
),

pairs as (
    select ci.hk_ingredient_h, cr.hk_reaction_h, count(*) as n_drug_event
    from ci
    inner join cr
        on cr.hk_faers_case_h = ci.hk_faers_case_h
    group by ci.hk_ingredient_h, cr.hk_reaction_h
    having count(*) >= {{ var('pv_min_case_count') }}
),

contingency as (
    select
        p.hk_ingredient_h,
        p.hk_reaction_h,
        p.n_drug_event,
        dt.n_drug - p.n_drug_event                                 as n_drug_other,
        et.n_event - p.n_drug_event                                as n_other_event,
        t.n_total - dt.n_drug - et.n_event + p.n_drug_event        as n_other_other,
        t.n_total
    from pairs p
    inner join drug_totals dt
        on dt.hk_ingredient_h = p.hk_ingredient_h
    inner join event_totals et
        on et.hk_reaction_h = p.hk_reaction_h
    cross join totals t
),

metrics as (
    select
        *,
        try_divide(
            try_divide(cast(n_drug_event as double), n_drug_event + n_drug_other),
            try_divide(cast(n_other_event as double), n_other_event + n_other_other)
        )                                                                                   as prr,
        try_divide(
            cast(n_drug_event as double) * n_other_other,
            cast(n_drug_other as double) * n_other_event
        )                                                                                   as ror,
        try_divide(
            cast(n_total as double)
                * pow(cast(n_drug_event as double) * n_other_other - cast(n_drug_other as double) * n_other_event, 2),
            cast(n_drug_event + n_drug_other as double) * (n_other_event + n_other_other)
                * (n_drug_event + n_other_event) * (n_drug_other + n_other_other)
        )                                                                                   as chi_square
    from contingency
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['i.ingredient_rxcui', 'r.reaction_bk']) }}  as ingredient_reaction_key,
        {{ dbt_utils.generate_surrogate_key(['i.ingredient_rxcui']) }}                   as ingredient_key,
        {{ dbt_utils.generate_surrogate_key(['r.reaction_bk']) }}                        as reaction_key,
        m.n_drug_event,
        m.n_drug_other,
        m.n_other_event,
        m.n_other_other,
        m.n_total,
        m.prr,
        m.ror,
        case when m.n_drug_other > 0 and m.n_other_event > 0 and m.n_other_other > 0
            then exp(ln(m.ror) - 1.96 * sqrt(
                1.0 / m.n_drug_event + 1.0 / m.n_drug_other + 1.0 / m.n_other_event + 1.0 / m.n_other_other))
        end                                                                              as ror_ci_lower,
        m.chi_square,
        coalesce(m.n_drug_event >= 3 and m.prr >= 2 and m.chi_square >= 4, false)       as is_signal
    from metrics m
    inner join {{ ref('hub_ingredient') }} i
        on i.hk_ingredient_h = m.hk_ingredient_h
    inner join {{ ref('hub_reaction') }} r
        on r.hk_reaction_h = m.hk_reaction_h
)

select * from final
