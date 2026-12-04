{{ config(materialized='view') }}

{%- set yaml_metadata -%}
source_model: 'bv_drug_ingredient'
ldts: 'load_ts'
rsrc: '!BV/RXNAV_MAPPING'
hashed_columns:
    hk_drug_h:
        - drug_bk
    hk_ingredient_h:
        - ingredient_rxcui
    hk_drug_ingredient_l:
        - drug_bk
        - ingredient_rxcui
    hd_drug_ingredient_s:
        is_hashdiff: true
        columns:
            - component_name
            - match_method
            - matched_rxcui
            - matched_tty
            - approx_score
{%- endset -%}

{{ datavault4dbt.stage(yaml_metadata=yaml_metadata) }}
