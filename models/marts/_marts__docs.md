{% docs patient_key %}Surrogate key of the patient (hash of patient_id). Joins to dim_patient.{% enddocs %}

{% docs provider_key %}Surrogate key of the provider (hash of provider_id). Joins to dim_provider.{% enddocs %}

{% docs organization_key %}Surrogate key of the organization (hash of organization_id). Joins to dim_organization.{% enddocs %}

{% docs payer_key %}Surrogate key of the payer (hash of payer_id). Joins to dim_payer.{% enddocs %}

{% docs encounter_key %}Surrogate key of the encounter (hash of encounter_id). Joins to fct_encounter.{% enddocs %}

{% docs code_key_fk %}Surrogate key of a SNOMED-CT or RxNorm code (hash of code_system + code). Joins to dim_code.code_key.{% enddocs %}

{% docs reason_code_key %}Code of the clinical reason (SNOMED-CT). Null if no reason recorded. Joins to dim_code.code_key.{% enddocs %}

{% docs date_key %}Date as integer yyyymmdd. Joins to dim_date.date_key.{% enddocs %}

{% docs costs_usd %}Amount in USD.{% enddocs %}