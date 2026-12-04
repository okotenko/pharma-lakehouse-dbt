# ADR-0010: Pharmacovigilance signals with disproportionality analysis

**Status:** Accepted
**Date:** 2026-12-04

## Context
FAERS contains spontaneous reports only — no exposure denominator. Standard pharmacovigilance practice (FDA, EMA) detects signals by comparing how often a reaction is reported for one drug versus all other drugs.

## Decision
- **Fact `fct_ingredient_reaction_signal`**, grain ingredient × MedDRA preferred term, built from the vault (current satellite rows).
- **Case universe:** FAERS cases with at least one mapped suspect drug and one reaction. Suspect roles = primary + secondary suspect (`pv_suspect_roles`), exact RxNorm matches only (`pv_include_approximate_matches`).
- **2×2 contingency** per pair (a, b, c, d) and metrics **PRR**, **ROR** with lower 95% CI, **chi-square**.
- **Signal flag** by Evans criteria: a ≥ 3, PRR ≥ 2, chi-square ≥ 4. Pairs with fewer than `pv_min_case_count` cases are not stored.
- **Link to Synthea:** `rpt_synthea_ingredient_signals` — ingredients prescribed to synthetic patients with their top 10 signals and exposure (patients, orders), ranked by number of cases.
- A singular test checks that every 2×2 table adds up to the case universe.

## Alternatives considered
- **Bayesian methods (EBGM, IC)** — more robust for small counts, but harder to explain and validate in SQL; PRR/ROR are the common baseline.
- **Drug-level (free text) instead of ingredient-level** — brands and salts would split counts of the same substance.

## Consequences
+ Transparent, testable metrics; thresholds are dbt vars.
+ Clinical data (Synthea) and safety data (FAERS) meet in one conformed dimension.
− Disproportionality shows reporting association, not causality; reporting bias (stimulated reporting, duplicates across manufacturers) is not corrected.
− Evans criteria are permissive on FAERS: 210,004 of 311,676 pairs (67%) are flagged (2024Q1–Q2, a ≥ 3). The flag is a screening filter, not a finding.
− Extreme PRR/ROR (hundreds to thousands) come from rare preferred terms reported in a few multi-drug cases, and from stimulated reporting (e.g. litigation batches): every co-reported drug inherits the same ratio. Reports therefore rank signals by case count, not by ratio.
− Masking / competition bias: when many other drugs (here other injectables) report the same reaction, the background rate rises and a known reaction can stay below PRR 2 (adalimumab × injection site pain: 370 cases, PRR 1.0).
− Links are insert-only: a drug or reaction removed in a later case version still counts (no effectivity satellite yet).
