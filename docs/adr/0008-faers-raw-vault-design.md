# ADR-0008: FAERS raw vault design

**Status:** Accepted
**Date:** 2026-12-03

## Context
FAERS arrives as quarterly batches (ADR-0007). 2024Q1 and Q2 contain 767,774 distinct cases; 35,529 of them appear in both quarters with a new case version.
Both quarters were loaded to Bronze in one run, so `_loaded_at` does not reflect the order in which the data was published.
Drug names are free text; outcomes (OUTC) have several rows per case version.

## Decision
- **Load date (ldts) = first day of the source quarter** (`2024q2` → 2024-04-01), not `_loaded_at`. History in satellites follows publication order, and reloading a quarter is idempotent.
- **Staging keeps one case version per case and quarter** (highest `caseversion`); drug and reaction lines are taken from that version only.
- **Hubs:** `hub_faers_case` (caseid), `hub_drug` (active ingredient `prod_ai`, fallback drug name, upper-cased), `hub_reaction` (MedDRA preferred term).
- **Links:** `link_faers_case_drug` with `drug_seq` as dependent child key in the link hash; `link_faers_case_reaction`.
- **Satellites:** `sat_faers_case` (demographics, dates, version, outcome flags), `sat_faers_case_drug` (role, dose, route). Each as v0 (incremental, insert-only) plus v1 view (`ledts`, `is_current`).
- **Outcomes are pivoted to boolean flags** in the case satellite instead of a multi-active satellite: the set of codes is small and fixed, and flags are directly usable in marts.
- datavault4dbt defaults: MD5 hash keys as string, aliases `ldts`, `rsrc`; static record sources `FDA/FAERS/<table>`.
- FAERS staging models are materialized as tables (millions of rows, read by several stages); vault stages stay views.

## Alternatives considered
- **ldts = `_loaded_at`** — both quarters would share one load date; versions could not be ordered.
- **Multi-active satellite for outcomes** — canonical Data Vault pattern for 1:n attributes, but adds complexity without analytical benefit here.
- **RxNorm code as drug business key** — not available in the ASCII files; mapping belongs to the business vault.

## Consequences
+ Real change history for 35k cases from the first two batches; new quarters are appended as new loads.
+ Raw vault stays source-faithful; normalization (RxNorm) is a separate business vault step.
− `hub_drug` contains spelling variants of the same ingredient until the business vault maps them.
− Several case versions published within one quarter collapse to the latest one.
