{{ config(materialized='view') }}

{%- set yaml_metadata -%}
source_model: 'stg_faers__case'
ldts: 'load_ts'
rsrc: '!FDA/FAERS/DEMO'
hashed_columns:
    hk_faers_case_h:
        - caseid
    hd_faers_case_s:
        is_hashdiff: true
        columns:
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
{%- endset -%}

{{ datavault4dbt.stage(yaml_metadata=yaml_metadata) }}
