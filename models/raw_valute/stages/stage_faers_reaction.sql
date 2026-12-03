{{ config(materialized='view') }}

{%- set yaml_metadata -%}
source_model: 'stg_faers__reaction'
ldts: 'load_ts'
rsrc: '!FDA/FAERS/REAC'
hashed_columns:
    hk_faers_case_h:
        - caseid
    hk_reaction_h:
        - reaction_bk
    hk_faers_case_reaction_l:
        - caseid
        - reaction_bk
{%- endset -%}

{{ datavault4dbt.stage(yaml_metadata=yaml_metadata) }}
