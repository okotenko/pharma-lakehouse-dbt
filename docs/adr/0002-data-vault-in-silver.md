# ADR-0002: Data Vault 2.0 in Silver, Kimball star schema in Gold

**Status:** Accepted
**Date:** 2026-11-27

## Context
The project integrates several sources: Synthea (synthetic patient records) and openFDA FAERS (adverse event reports, loaded as quarterly batches); ClinicalTrials.gov may follow.
FAERS attributes change between quarters, so history and auditability are required.
Consumers (BI, analysts) need simple, denormalized models.

## Decision
- **Silver** holds staging models (typed, cleaned views) and the **raw vault** (hubs, links, satellites; incremental).
- A **business vault** adds cross-source logic, e.g. mapping drugs to RxNorm.
- **Gold** holds **Kimball** marts (`dim_*`, `fct_*`) built on top of the vault.
- For the first iteration, Synthea goes directly staging → Kimball; FAERS goes through the vault. Synthea may be added to the vault later.

## Alternatives considered
- **Kimball only** — simple, but no source-independent history and harder to add new sources.
- **Data Vault only** — auditable, but too many joins for direct reporting.
- **Separate, parallel models of the same data** — demonstrates each approach in isolation, but does not reflect a realistic architecture.

## Consequences
+ Each approach is used where it fits: Vault for integration and history, Kimball for consumption.
+ New sources are added to the vault without redesigning the marts.
− More models and hash-key logic to maintain.
− The vault is not intended for direct querying by BI tools.