{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
parent_hashkey: 'hk_ingredient_h'
src_hashdiff: 'hd_ingredient_s'
src_payload:
    - ingredient_name
source_model: 'stage_rxnav_ingredient'
{%- endset -%}

{{ datavault4dbt.sat_v0(yaml_metadata=yaml_metadata) }}
