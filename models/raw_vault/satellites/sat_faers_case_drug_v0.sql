{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
parent_hashkey: 'hk_faers_case_drug_l'
src_hashdiff: 'hd_faers_case_drug_s'
src_payload:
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
source_model: 'stage_faers_drug'
{%- endset -%}

{{ datavault4dbt.sat_v0(yaml_metadata=yaml_metadata) }}
