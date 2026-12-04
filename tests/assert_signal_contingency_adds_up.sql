-- Every 2x2 table must add up to the case universe and contain no negative cells.

select *
from {{ ref('fct_ingredient_reaction_signal') }}
where n_drug_event + n_drug_other + n_other_event + n_other_other <> n_total
   or least(n_drug_event, n_drug_other, n_other_event, n_other_other) < 0
