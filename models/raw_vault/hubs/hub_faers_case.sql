{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
hashkey: 'hk_faers_case_h'
business_keys:
    - caseid
source_models: stage_faers_case
{%- endset -%}

{{ datavault4dbt.hub(yaml_metadata=yaml_metadata) }}
