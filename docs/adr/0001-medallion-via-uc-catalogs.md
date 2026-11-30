# ADR-0001: Medallion layers as Unity Catalog catalogs

**Status:** Accepted
**Date:** 2026-11-27

## Context
The project follows a medallion architecture (Bronze → Silver → Gold) on Databricks Free Edition with Unity Catalog.
Only one workspace is available, and dbt needs separate development and production environments.
Unity Catalog has a three-level namespace: `catalog.schema.table`.

## Decision
- One catalog per layer: `bronze`, `silver`, `gold`.
- Environment is expressed by the schema: `dbt_lakehouse_dev` (dev), `dbt_lakehouse_prod` (prod).
  Example: `silver.dbt_lakehouse_dev.hub_patient`, `gold.dbt_lakehouse_prod.fct_encounter`.
- `bronze` is loaded outside dbt and shared by both environments (`bronze.synthea.*`, `bronze.landing.files`).
- dbt assigns the catalog per folder via `+database` in `dbt_project.yml`; the default `generate_database_name` macro is sufficient.

## Alternatives considered
- **One catalog, schema per layer** (`workspace.bronze`, `workspace.silver`) — simpler, but layers cannot be governed separately and dev/prod would need schema-name prefixes.
- **Catalog per environment, schema per layer** (`dev.silver`, `prod.gold`) — common in enterprises with several workspaces; less visible layer separation and needs a custom `generate_schema_name`.

## Consequences
+ Layers are visible and governable at catalog level (grants, ownership).
+ No custom macros needed for catalog routing.
− Dev and prod share catalogs; isolation exists only at schema level.
− Bronze has no dev/prod split; reloading Bronze affects both environments.