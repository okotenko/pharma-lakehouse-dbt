{{ config(materialized='view') }}

{%- set yaml_metadata -%}
source_model: 'stg_faers__drug'
ldts: 'load_ts'
rsrc: '!FDA/FAERS/DRUG'
hashed_columns:
    hk_faers_case_h:
        - caseid
    hk_drug_h:
        - drug_bk
    hk_faers_case_drug_l:
        - caseid
        - drug_bk
        - drug_seq
    hd_faers_case_drug_s:
        is_hashdiff: true
        columns:
            - drug_seq
            - drug_role
            - drug_name
            - active_ingredient
            - route
            - dose_text
            - dose_amount
            - dose_unit
            - dose_form
            - dose_freq
            - dechallenge
            - rechallenge
{%- endset -%}

{{ datavault4dbt.stage(yaml_metadata=yaml_metadata) }}
