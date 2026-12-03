-- Link hash includes drug_seq (dependent child key): one case can contain the same drug twice with different roles or doses.

{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
link_hashkey: 'hk_faers_case_drug_l'
foreign_hashkeys:
    - 'hk_faers_case_h'
    - 'hk_drug_h'
source_models: stage_faers_drug
{%- endset -%}

{{ datavault4dbt.link(yaml_metadata=yaml_metadata) }}
