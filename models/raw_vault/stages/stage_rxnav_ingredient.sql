{{ config(materialized='view') }}

{%- set yaml_metadata -%}
source_model: 'stg_rxnav__ingredient'
ldts: 'load_ts'
rsrc: '!NLM/RXNAV'
hashed_columns:
    hk_ingredient_h:
        - ingredient_rxcui
    hd_ingredient_s:
        is_hashdiff: true
        columns:
            - ingredient_name
{%- endset -%}

{{ datavault4dbt.stage(yaml_metadata=yaml_metadata) }}
