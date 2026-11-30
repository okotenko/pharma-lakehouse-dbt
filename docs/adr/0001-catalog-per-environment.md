# ADR-0001: Catalog per environment, medallion layers as schemas

**Status:** Accepted
**Date:** 2026-11-30

## Context
The project follows a medallion architecture (Bronze → Silver → Gold) on Databricks Free Edition with Unity Catalog (`catalog.schema.object`, no nested catalogs).
dbt needs separate development and production environments; only one workspace is available.
Unity Catalog governance guidance recommends catalogs per environment with medallion schemas per project.

## Decision
- One catalog per environment, prefixed with the project domain: `pharma_dev`, `pharma_prod`.
- Medallion layers are schemas: `bronze`, `silver`, `gold`.
  Example: `pharma_dev.silver.stg_synthea__patients`, `pharma_prod.gold.dim_patient`.
- Bronze tables are prefixed with their source (`bronze.synthea_patients`, later `bronze.faers_*`); raw files land in the volume `bronze.landing`.
- dbt: each environment has its own connection with its catalog (`pharma_dev` / `pharma_prod`); models set the layer via `+schema`; a custom `generate_schema_name` uses the layer name as-is.
- Sources resolve the catalog from `target.database`, so dev reads dev-bronze and prod reads prod-bronze.

## Alternatives considered
- **Catalog per layer** (`pharma_bronze.dbt_dev.*`) — clear layer separation, no custom macro, but environments share catalogs and are isolated only at schema level; not the canonical Unity Catalog pattern.
- **One catalog, layer + environment in the schema name** (`pharma.silver_dev`) — single node in the catalog tree, but mixes two concerns in one name.

## Consequences
+ Follows Databricks governance guidance; dev and prod are isolated at catalog level (grants, ownership, future workspace-catalog binding).
+ Identical structure in both environments; code is promoted without changes.
− Bronze is loaded per environment (ingestion takes an `env` parameter).
− A custom `generate_schema_name` macro is required.
− No per-developer schemas; acceptable for a single-developer project.