-- Satellite v1: v0 plus virtual load end date (ledts) and is_current flag.

{{ config(materialized='view') }}

{%- set yaml_metadata -%}
sat_v0: 'sat_ingredient_v0'
hashkey: 'hk_ingredient_h'
hashdiff: 'hd_ingredient_s'
ledts_alias: 'ledts'
add_is_current_flag: true
{%- endset -%}

{{ datavault4dbt.sat_v1(yaml_metadata=yaml_metadata) }}
