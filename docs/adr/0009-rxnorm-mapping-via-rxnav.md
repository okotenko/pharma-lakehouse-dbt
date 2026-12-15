# ADR-0009: RxNorm ingredient mapping via RxNav in the business vault

**Status:** Accepted
**Date:** 2026-12-04

## Context
FAERS drug names are free text (`prod_ai`, fallback `drugname`): salt forms, brand names, combination products (`ACETAMINOPHEN\HYDROCODONE BITARTRATE`), typos.
Synthea medications carry RxNorm codes of clinical or branded drugs (SCD/SBD), not ingredients.
To compare both sources a common key is needed: the **RxNorm ingredient** (term type IN).
Databricks Free Edition can reach the NLM RxNav REST API (no key, max. 20 requests/second).

## Decision
- **Lookup in ingestion, not in dbt:** notebook `ingestion/03_load_rxnav_bronze` calls RxNav and stores results in `bronze.rxnav_ingredient_lookup`. dbt stays declarative and reproducible; API calls are cached and incremental.
- **FAERS names:** `drug_bk` is split on `\` into components (same rule in notebook and dbt). Components with at least `min_reports` reports are looked up:
  1. `rxcui.json?search=2` — exact, then normalized match (ignores word order and salt forms) → `match_method = exact`;
  2. fallback `approximateTerm.json` (best candidate, score stored) → `approximate`;
  3. matched concept → ingredients via `properties` (already IN) or `related?tty=IN` (BN, PIN, SCD, SBD, MIN).
- **Synthea codes:** each RxNorm code → its ingredients (`match_method = rxcui`).
- **Data Vault placement:** `hub_ingredient` + `sat_ingredient` in the raw vault (RxNav is a source system). The split-and-match rule is a soft rule, so `link_drug_ingredient` + `sat_drug_ingredient` (match method, matched RxCUI, score) live in the **business vault**.
- **Gold:** `dim_ingredient` is conformed between FAERS and Synthea; `bridge_medication_ingredient` maps Synthea medication codes to ingredients (many-to-many).
- Mapping quality is a model, not a one-off query: `rpt_faers_rxnorm_match_rate`.

## Alternatives considered
- **Python model / UDF calling the API inside dbt** — non-deterministic builds, rate limits on every run, secrets/network inside transformations.
- **Full RxNorm release files** — exact and offline, but requires a UMLS license and a 1+ GB load; too heavy for a portfolio project.
- **String matching against Synthea descriptions only** — covers only drugs present in Synthea, no normalization of brands and salts.

## Consequences
+ FAERS and Synthea are joinable at ingredient level; brands, salts and combinations resolve to the same key.
+ Every mapping is auditable (method, matched concept, score) and versioned in a satellite.
− Approximate matches can be wrong; they are excluded from signals by default (`pv_include_approximate_matches`).
− Names below `min_reports` are not looked up (`not_queried`); long-tail coverage traded for API calls.
− Ingestion depends on an external API; failed lookups are retried on the next run.
