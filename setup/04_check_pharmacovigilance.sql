-- Pharmacovigilance pipeline: post-build checks for FAERS raw vault, RxNorm business vault and gold marts.
-- Run after: dbt build (or: dbt build --select staging.faers+ staging.rxnav+ marts.pharmacovigilance).
-- Switch catalog for prod. Each block states what a healthy result looks like.

USE CATALOG pharma_dev;

-- 1. Placement: all vault objects in silver, marts in gold.
--    Expected: hub_/link_/sat_/stage_/bv_ only in silver; dim_/fct_/bridge_/rpt_ (pharmacovigilance) only in gold.
SELECT table_schema, table_type, count(*) AS objects, array_join(array_sort(collect_list(table_name)), ', ') AS names
FROM information_schema.tables
WHERE table_name RLIKE '^(hub|link|sat|stage|bv)_'
   OR table_name IN ('dim_ingredient', 'dim_reaction', 'bridge_medication_ingredient',
                     'fct_ingredient_reaction_signal', 'rpt_synthea_ingredient_signals', 'rpt_faers_rxnorm_match_rate')
GROUP BY ALL
ORDER BY table_schema, table_type;

-- 2. Vault volumes. Expected: hub_faers_case = distinct caseid in bronze DEMO;
--    link rows >= hub rows; satellite v0 rows >= hub rows (history adds rows).
SELECT 'hub_faers_case' AS object,              count(*) AS rows FROM silver.hub_faers_case
UNION ALL SELECT 'hub_drug',                    count(*) FROM silver.hub_drug
UNION ALL SELECT 'hub_reaction',                count(*) FROM silver.hub_reaction
UNION ALL SELECT 'hub_ingredient',              count(*) FROM silver.hub_ingredient
UNION ALL SELECT 'link_faers_case_drug',        count(*) FROM silver.link_faers_case_drug
UNION ALL SELECT 'link_faers_case_reaction',    count(*) FROM silver.link_faers_case_reaction
UNION ALL SELECT 'link_drug_ingredient',        count(*) FROM silver.link_drug_ingredient
UNION ALL SELECT 'sat_faers_case_v0',           count(*) FROM silver.sat_faers_case_v0
UNION ALL SELECT 'sat_faers_case_drug_v0',      count(*) FROM silver.sat_faers_case_drug_v0
UNION ALL SELECT 'sat_drug_ingredient_v0',      count(*) FROM silver.sat_drug_ingredient_v0
UNION ALL SELECT 'bronze distinct caseid',      count(DISTINCT caseid) FROM bronze.faers_demo;

-- 3. Satellite history (cases reported in two quarters).
--    Expected: 2 rows per case; Q1 row is_current = false, ledts = 2024-03-31 23:59:59.999;
--    Q2 row is_current = true, ledts = 8888-12-31. Unchanged cases keep one row (insert on hashdiff change only).
WITH multi AS (
    SELECT hk_faers_case_h
    FROM silver.sat_faers_case
    GROUP BY 1
    HAVING count(*) > 1
)
SELECT h.caseid, s.case_version, s.ldts, s.ledts, s.is_current
FROM silver.sat_faers_case s
JOIN silver.hub_faers_case h USING (hk_faers_case_h)
WHERE s.hk_faers_case_h IN (SELECT hk_faers_case_h FROM multi)
ORDER BY h.caseid, s.ldts
LIMIT 20;

-- 4. Exactly one current satellite row per hash key. Expected: 0 rows.
SELECT 'sat_faers_case' AS sat, hk_faers_case_h AS hk, count(*) AS current_rows
FROM silver.sat_faers_case WHERE is_current GROUP BY 1, 2 HAVING count(*) <> 1
UNION ALL
SELECT 'sat_drug_ingredient', hk_drug_ingredient_l, count(*)
FROM silver.sat_drug_ingredient WHERE is_current GROUP BY 1, 2 HAVING count(*) <> 1;

-- 5. RxNorm mapping coverage, weighted by FAERS drug lines.
--    Expected: mapped (exact) > 90% of drug lines; not_mapped + not_queried < 2%.
SELECT *
FROM gold.rpt_faers_rxnorm_match_rate
ORDER BY drug_lines DESC;

-- 6. Most frequent unmapped drug names: candidates for manual mapping or a lower min_reports.
SELECT c.drug_bk, c.component_name, c.match_method, count(*) AS drug_lines
FROM silver.bv_drug_component c
JOIN silver.hub_drug h ON h.drug_bk = c.drug_bk
JOIN silver.link_faers_case_drug l ON l.hk_drug_h = h.hk_drug_h
WHERE NOT c.is_mapped
GROUP BY ALL
ORDER BY drug_lines DESC
LIMIT 25;

-- 7. Synthea bridge: every medication code resolves to at least one ingredient. Expected: 0 rows.
SELECT DISTINCT f.medication_code_key
FROM gold.fct_medication f
LEFT JOIN gold.bridge_medication_ingredient b ON b.medication_code_key = f.medication_code_key
WHERE b.medication_code_key IS NULL;

-- 8. Signal overview. 2024Q1-Q2 reference: ~766k cases, ~312k pairs, ~67% flagged (Evans criteria are permissive).
SELECT count(*)              AS pairs,
       count_if(is_signal)   AS signals,
       round(100 * count_if(is_signal) / count(*), 1) AS pct_signal,
       max(n_total)          AS cases_in_analysis
FROM gold.fct_ingredient_reaction_signal;

-- 9. Signal share by case count. Expected: share rises with case count (chi-square passes easily for large a).
SELECT
    CASE WHEN n_drug_event < 5  THEN '3-4'
         WHEN n_drug_event < 10 THEN '5-9'
         WHEN n_drug_event < 50 THEN '10-49'
         ELSE '50+' END                          AS cases_bucket,
    count(*)                                     AS pairs,
    count_if(is_signal)                          AS signals,
    round(100 * count_if(is_signal) / count(*), 1) AS pct_signal
FROM gold.fct_ingredient_reaction_signal
GROUP BY 1
ORDER BY min(n_drug_event);

-- 10. Positive controls: known adverse reactions. Expected: is_signal = true, PRR > 2.
--     Exception: adalimumab x injection site pain stays near PRR 1 (masking by other injectables).
SELECT i.ingredient_name, r.reaction_pt, s.n_drug_event, round(s.prr, 1) AS prr,
       round(s.ror_ci_lower, 1) AS ror_ci_lower, s.is_signal
FROM gold.fct_ingredient_reaction_signal s
JOIN gold.dim_ingredient i USING (ingredient_key)
JOIN gold.dim_reaction r USING (reaction_key)
WHERE (i.ingredient_name = 'semaglutide'  AND r.reaction_pt IN ('NAUSEA', 'VOMITING'))
   OR (i.ingredient_name = 'isotretinoin' AND r.reaction_pt = 'DEPRESSION')
   OR (i.ingredient_name = 'adalimumab'   AND r.reaction_pt = 'INJECTION SITE PAIN')
ORDER BY 1, 2;

-- 11. Report for Synthea: top signals per prescribed ingredient (ranked by case count).
--     Expected: recognizable reactions at the top (e.g. acetaminophen: overdose / hepatotoxicity),
--     rare preferred terms with extreme PRR further down.
SELECT ingredient_name, patients_exposed, signal_rank, reaction_pt, faers_cases,
       round(prr, 1) AS prr, round(ror_ci_lower, 1) AS ror_ci_lower
FROM gold.rpt_synthea_ingredient_signals
ORDER BY patients_exposed DESC, signal_rank
LIMIT 30;

-- 12. Extreme ratios: rare preferred terms in a few multi-drug cases. Informational, not an error.
SELECT r.reaction_pt, s.n_drug_event + s.n_other_event AS reaction_cases_total,
       count(*) AS ingredients_with_prr_over_100
FROM gold.fct_ingredient_reaction_signal s
JOIN gold.dim_reaction r USING (reaction_key)
WHERE s.prr > 100
GROUP BY ALL
ORDER BY ingredients_with_prr_over_100 DESC
LIMIT 15;
