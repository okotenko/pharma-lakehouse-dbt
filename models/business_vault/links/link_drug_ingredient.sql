-- Business vault link: FAERS drug (free text) -> RxNorm ingredient. Many-to-many: combination products have several ingredients.

{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
link_hashkey: 'hk_drug_ingredient_l'
foreign_hashkeys:
    - 'hk_drug_h'
    - 'hk_ingredient_h'
source_models: stage_bv_drug_ingredient
{%- endset -%}

{{ datavault4dbt.link(yaml_metadata=yaml_metadata) }}
