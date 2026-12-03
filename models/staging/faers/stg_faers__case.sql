-- Grain: one case per quarter (latest case version received in that quarter).
-- Outcomes (OUTC) are pivoted to flags; load_ts = quarter start (ADR-0008).

with demo as (
    select * from {{ source('faers', 'demo') }}
),

outc as (
    select * from {{ source('faers', 'outc') }}
),

latest_version as (
    select *
    from demo
    qualify row_number() over (
        partition by caseid, _quarter
        order by try_cast(caseversion as int) desc, try_cast(primaryid as bigint) desc
    ) = 1
),

outcomes as (
    select
        primaryid,
        _quarter,
        bool_or(outc_cod = 'DE') as is_death,
        bool_or(outc_cod = 'LT') as is_life_threatening,
        bool_or(outc_cod = 'HO') as is_hospitalization,
        bool_or(outc_cod = 'DS') as is_disability,
        bool_or(outc_cod = 'CA') as is_congenital_anomaly,
        bool_or(outc_cod = 'RI') as is_required_intervention,
        bool_or(outc_cod = 'OT') as is_other_serious
    from outc
    group by primaryid, _quarter
),

final as (
    select
        d.primaryid,
        d.caseid,
        try_cast(d.caseversion as int)                       as case_version,
        d.i_f_code                                           as initial_or_followup,
        {{ parse_faers_date('d.event_dt') }}                 as event_date,
        {{ parse_faers_date('d.init_fda_dt') }}              as initial_fda_date,
        {{ parse_faers_date('d.fda_dt') }}                   as fda_date,
        d.rept_cod                                           as report_type,
        {{ clean_text('d.mfr_sndr') }}                       as manufacturer_sender,
        round(case upper(d.age_cod)
            when 'DEC' then try_cast(d.age as double) * 10
            when 'YR'  then try_cast(d.age as double)
            when 'MON' then try_cast(d.age as double) / 12
            when 'WK'  then try_cast(d.age as double) / 52
            when 'DY'  then try_cast(d.age as double) / 365
            when 'HR'  then try_cast(d.age as double) / 8760
        end, 1)                                              as age_years,
        nullif(upper(d.sex), 'UNK')                          as sex,
        round(case upper(d.wt_cod)
            when 'KG'  then try_cast(d.wt as double)
            when 'LBS' then try_cast(d.wt as double) * 0.453592
        end, 1)                                              as weight_kg,
        d.occp_cod                                           as reporter_occupation,
        d.reporter_country,
        d.occr_country                                       as occurrence_country,
        coalesce(o.is_death, false)                          as is_death,
        coalesce(o.is_life_threatening, false)               as is_life_threatening,
        coalesce(o.is_hospitalization, false)                as is_hospitalization,
        coalesce(o.is_disability, false)                     as is_disability,
        coalesce(o.is_congenital_anomaly, false)             as is_congenital_anomaly,
        coalesce(o.is_required_intervention, false)          as is_required_intervention,
        coalesce(o.is_other_serious, false)                  as is_other_serious,
        d._quarter                                           as source_quarter,
        {{ faers_quarter_start('d._quarter') }}              as load_ts
    from latest_version d
    left join outcomes o
        on d.primaryid = o.primaryid
       and d._quarter = o._quarter
)

select * from final
