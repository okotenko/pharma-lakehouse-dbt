# ADR-0005: dbt development in Studio IDE, local work via platform-connected VS Code

**Status:** Accepted
**Date:** 2026-11-30

## Context
dbt code can be developed in the browser (dbt platform Studio IDE) or locally in VS Code.
Locally there are two options: the dbt VS Code extension / dbt CLI connected to dbt platform, or standalone dbt Core with `dbt-databricks` and a local `profiles.yml`.
Working in two places in parallel risks Git conflicts, overwritten dev tables and version drift.

## Decision
- **Primary:** dbt platform Studio IDE.
- **Local (later):** dbt VS Code extension / dbt CLI **connected to dbt platform** — same project, credentials and environments, no second setup.
- **dbt Core is not used in this repository**; it is used in the related project `pharma-dwh`.
- The Git repository is the single source of truth for both.

## Rules
1. Always `pull` before and `push` after working; never edit the same branch in UI and locally at the same time.
2. Local and UI use the same dbt version (release track) as the dev environment.
3. If dbt Core is ever used here: separate target schema (e.g. `dbt_okotenko_local`) and token only via environment variable — `token: "{{ env_var('DATABRICKS_TOKEN') }}"`; `profiles.yml` is never committed.

## Alternatives considered
- **dbt Core + local `profiles.yml`** — full control and no platform dependency, but a second setup to maintain (credentials, versions, target schemas).
- **UI only** — simplest, but no experience with local tooling common in companies.

## Consequences
+ One configuration for UI and local work; no credential duplication.
+ Local development experience close to typical company setups.
− Local work depends on dbt platform availability and plan limits.
− Discipline needed with Git sync when switching between UI and local.