# ADR-0007: FAERS quarterly ASCII files as pharmacovigilance source

**Status:** Accepted
**Date:** 2026-12-03

## Context
The Data Vault layer needs a real-world source with multiple batches and changing records.
FDA Adverse Event Reporting System (FAERS) data is available in two forms: the openFDA API (JSON, latest version of each report)
and quarterly ASCII extracts (7 relational tables, every quarter contains new and updated case versions).
Both are reachable from Databricks Free Edition; `rxnav.nlm.nih.gov` (RxNorm API) is reachable as well.

## Decision
- Use the **quarterly ASCII files** (`faers_ascii_<yyyy>q<n>.zip`), starting with 2024Q1 and 2024Q2; further quarters are loaded as new batches.
- Ingestion notebook downloads the zip into the landing volume, extracts the 7 tables and loads them into `bronze.faers_<entity>` with `_quarter`, `_source_file`, `_loaded_at`; reloading a quarter replaces only that quarter.
- Link to Synthea at **ingredient level** via RxNorm (RxNav API) in the business vault; there is no patient-level link.

## Alternatives considered
- **openFDA API** — harmonized fields (incl. `openfda.rxcui`), but only the latest report version, request limits and nested JSON; no natural history for satellites.
- **Download outside Databricks** (GitHub Actions → volume) — not needed, the source is reachable from the workspace.

## Consequences
+ Real change history: the same `caseid` arrives with a new `caseversion` in later quarters — the core use case for satellites.
+ Industry-standard format used in pharmacovigilance.
− Drug names are free text; mapping to RxNorm will not reach 100 % and is tracked as a data quality metric.
− Large files (DRUG, REAC have millions of rows per quarter) — loads are batched per quarter.
− FAERS reports do not prove causality and contain duplicates; marts are a demonstration, not medical conclusions.
