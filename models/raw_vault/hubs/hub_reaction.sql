{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
hashkey: 'hk_reaction_h'
business_keys:
    - reaction_bk
source_models: stage_faers_reaction
{%- endset -%}

{{ datavault4dbt.hub(yaml_metadata=yaml_metadata) }}
