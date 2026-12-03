{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
hashkey: 'hk_drug_h'
business_keys:
    - drug_bk
source_models: stage_faers_drug
{%- endset -%}

{{ datavault4dbt.hub(yaml_metadata=yaml_metadata) }}
