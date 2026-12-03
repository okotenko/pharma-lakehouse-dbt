# ADR-0004: Bronze layer as Delta tables loaded outside dbt

**Status:** Accepted
**Date:** 2026-11-30

## Context
Raw Synthea CSV files land in the Unity Catalog volume `pharma_<env>.bronze.landing`.
dbt on Databricks could read them directly, either with `read_files()` inside a model or with the `streaming_table` materialization.

## Decision
- A separate ingestion notebook (`ingestion/01_load_synthea_bronze`, parameter `env`) loads every CSV into a Delta table `pharma_<env>.bronze.synthea_<file>`.
- All columns are loaded as `string`; typing happens in Silver staging.
- Each row gets lineage metadata: `_source_file`, `_loaded_at`.
- dbt reads Bronze only through `source()`.
- Row counts are reconciled after each load (`setup/01_check_synthea_bronze.sql`, `setup/02_check_faers_bronze.sql`).

## Alternatives considered
- **`read_files()` inside dbt models** — no ingestion step, but no `source()`, freshness or source tests, and staging views would re-parse CSV files on every query.
- **dbt `streaming_table`** — incremental file ingestion inside dbt, but couples ingestion to dbt runs and mixes EL with T.

## Consequences
+ dbt sources, freshness checks, tests and lineage work on tables.
+ Loads are reproducible and auditable (metadata columns, Delta time travel).
+ Columnar Delta storage instead of re-parsing CSV.
+ Clear separation: ingestion = EL, dbt = T.
− An extra ingestion step to run, schedule and maintain.
