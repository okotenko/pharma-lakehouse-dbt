{{ config(materialized='incremental') }}

{%- set yaml_metadata -%}
parent_hashkey: 'hk_faers_case_h'
src_hashdiff: 'hd_faers_case_s'
src_payload:
    - primaryid
    - case_version
    - initial_or_followup
    - event_date
    - initial_fda_date
    - fda_date
    - report_type
    - manufacturer_sender
    - age_years
    - sex
    - weight_kg
    - reporter_occupation
    - reporter_country
    - occurrence_country
    - is_death
    - is_life_threatening
    - is_hospitalization
    - is_disability
    - is_congenital_anomaly
    - is_required_intervention
    - is_other_serious
source_model: 'stage_faers_case'
{%- endset -%}

{{ datavault4dbt.sat_v0(yaml_metadata=yaml_metadata) }}
