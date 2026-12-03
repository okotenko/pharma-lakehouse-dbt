{{ config(materialized='view') }}

{%- set yaml_metadata -%}
sat_v0: 'sat_faers_case_drug_v0'
hashkey: 'hk_faers_case_drug_l'
hashdiff: 'hd_faers_case_drug_s'
ledts_alias: 'ledts'
add_is_current_flag: true
{%- endset -%}

{{ datavault4dbt.sat_v1(yaml_metadata=yaml_metadata) }}
