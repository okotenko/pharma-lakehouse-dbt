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
- **Link to Synthea:** `rpt_synthea_ingredient_signals` — ingredients prescribed to synthetic patients with their top 10 signals and exposure (patients, orders).
- A singular test checks that every 2×2 table adds up to the case universe.

## Alternatives considered
- **Bayesian methods (EBGM, IC)** — more robust for small counts, but harder to explain and validate in SQL; PRR/ROR are the common baseline.
- **Drug-level (free text) instead of ingredient-level** — brands and salts would split counts of the same substance.

## Consequences
+ Transparent, testable metrics; thresholds are dbt vars.
+ Clinical data (Synthea) and safety data (FAERS) meet in one conformed dimension.
− Disproportionality shows reporting association, not causality; reporting bias (stimulated reporting, duplicates across manufacturers) is not corrected.
− Links are insert-only: a drug or reaction removed in a later case version still counts (no effectivity satellite yet).
