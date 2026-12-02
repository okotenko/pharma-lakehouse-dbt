# ADR-0006: Star schema with hash-based surrogate keys

**Status:** Accepted
**Date:** 2026-12-02

## Context
The Gold layer serves BI and analysts. Organizations are linked to providers, and procedures reference encounters only.
Dimensions need stable surrogate keys; facts need foreign keys to them.

## Decision
- **Star, not snowflake:** dimensions are denormalized (e.g. `dim_provider` carries organization name and city).
  Facts inherit context from their parent where the source lacks it (e.g. `fct_procedure` gets provider, organization, payer from the encounter).
- **Hash surrogate keys** via `dbt_utils.generate_surrogate_key` (MD5 over business keys).
  Facts compute foreign keys with the same function — no lookups or joins to dimensions during the load.
- **Conformed code dimension** (`dim_code`) keyed by code system + code; optional codes (e.g. `reason_code`) get a key only when present.
- **Referential integrity** is enforced by dbt `relationships` tests on every fact foreign key.
- **Date keys** are integers `yyyymmdd` referencing `dim_date`.

## Alternatives considered
- **Snowflake schema** (provider → organization) — less redundancy, but more joins for every report.
- **Integer sequence keys** — compact, but require lookups and an ordered load; not deterministic across environments.

## Consequences
+ Simple joins for BI; facts and dimensions can be built in parallel.
+ Keys are deterministic: identical in dev and prod, reproducible on rebuild.
− String keys (32 chars) use more storage than integers.
− Orphan foreign keys are not prevented at load time, only detected by tests.
