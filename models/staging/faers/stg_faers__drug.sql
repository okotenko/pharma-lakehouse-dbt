-- Grain: one drug line (drug_seq) of the case version kept in stg_faers__case.
-- drug_bk = active ingredient (prod_ai), falls back to the free-text drug name; RxNorm mapping follows in the business vault.

with drug as (
    select * from {{ source('faers', 'drug') }}
),

cases as (
    select primaryid, caseid, source_quarter, load_ts
    from {{ ref('stg_faers__case') }}
),

final as (
    select
        d.primaryid,
        d.caseid,
        try_cast(d.drug_seq as int)                                   as drug_seq,
        upper(trim(coalesce(nullif(trim(d.prod_ai), ''), d.drugname))) as drug_bk,
        d.role_cod                                                    as drug_role,
        {{ clean_text('d.drugname') }}                                as drug_name,
        {{ clean_text('d.prod_ai') }}                                 as active_ingredient,
        d.route,
        {{ clean_text('d.dose_vbm') }}                                as dose_text,
        try_cast(d.dose_amt as double)                                as dose_amount,
        d.dose_unit,
        d.dose_form,
        d.dose_freq,
        d.dechal                                                      as dechallenge,
        d.rechal                                                      as rechallenge,
        c.source_quarter,
        c.load_ts
    from drug d
    inner join cases c
        on d.primaryid = c.primaryid
       and d._quarter = c.source_quarter
    where coalesce(nullif(trim(d.prod_ai), ''), nullif(trim(d.drugname), '')) is not null
)

select * from final
