{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
link_hashkey: 'hk_faers_case_reaction_l'
foreign_hashkeys:
    - 'hk_faers_case_h'
    - 'hk_reaction_h'
source_models: stage_faers_reaction
{%- endset -%}

{{ datavault4dbt.link(yaml_metadata=yaml_metadata) }}
