-- Grain: one reaction (MedDRA preferred term) per case version kept in stg_faers__case.

with reac as (
    select * from {{ source('faers', 'reac') }}
),

cases as (
    select primaryid, caseid, source_quarter, load_ts
    from {{ ref('stg_faers__case') }}
),

final as (
    select
        r.primaryid,
        r.caseid,
        upper(trim(r.pt))             as reaction_bk,
        min({{ clean_text('r.pt') }}) as reaction_pt,
        c.source_quarter,
        c.load_ts
    from reac r
    inner join cases c
        on r.primaryid = c.primaryid
       and r._quarter = c.source_quarter
    where nullif(trim(r.pt), '') is not null
    group by r.primaryid, r.caseid, upper(trim(r.pt)), c.source_quarter, c.load_ts
)

select * from final
