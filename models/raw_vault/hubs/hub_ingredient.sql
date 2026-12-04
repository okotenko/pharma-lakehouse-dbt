{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
hashkey: 'hk_ingredient_h'
business_keys:
    - ingredient_rxcui
source_models: stage_rxnav_ingredient
{%- endset -%}

{{ datavault4dbt.hub(yaml_metadata=yaml_metadata) }}
