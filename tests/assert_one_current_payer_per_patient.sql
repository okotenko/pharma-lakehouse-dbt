-- SCD2 integrity: every patient has exactly one current coverage period.

select
    patient_id,
    count_if(is_current) as current_rows
from {{ ref('dim_patient_payer') }}
group by patient_id
having count_if(is_current) != 1