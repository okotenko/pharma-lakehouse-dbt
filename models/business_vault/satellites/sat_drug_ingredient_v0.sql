{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
parent_hashkey: 'hk_drug_ingredient_l'
src_hashdiff: 'hd_drug_ingredient_s'
src_payload:
    - component_name
    - match_method
    - matched_rxcui
    - matched_tty
    - approx_score
source_model: 'stage_bv_drug_ingredient'
{%- endset -%}

{{ datavault4dbt.sat_v0(yaml_metadata=yaml_metadata) }}
