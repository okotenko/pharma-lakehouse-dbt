# pharma-lakehouse-dbt

Lakehouse showcase on **Databricks + dbt**: medallion architecture with a Kimball star schema on synthetic healthcare data ([Synthea](https://synthetichealth.github.io/synthea/)) and a Data Vault 2.0 on real drug safety reports ([FDA FAERS](https://fis.fda.gov/extensions/FPD-QDE-FAERS/FPD-QDE-FAERS.html)), joined at RxNorm ingredient level into a pharmacovigilance mart.
Built to demonstrate data engineering practices end to end — ingestion, layered modeling, data quality, testing, documentation and architecture decisions.

## Architecture

```mermaid
flowchart LR
    subgraph src[Source]
        csv[Synthea CSV<br/>16 files]
    end
    subgraph bronze[Bronze · Delta]
        vol[(Volume<br/>landing)]
        raw[synthea_* tables<br/>all strings + lineage cols]
    end
    subgraph silver[Silver · dbt views]
        stg[stg_synthea__*<br/>typed · cleaned · PII removed]
    end
    subgraph gold[Gold · dbt tables]
        dims[dim_patient · dim_provider<br/>dim_organization · dim_payer<br/>dim_patient_payer SCD2<br/>dim_date · dim_code]
        facts[fct_encounter · fct_medication<br/>fct_procedure · fct_condition]
    end
    csv --> vol
    vol -->|PySpark notebook| raw
    raw -->|dbt source| stg --> dims & facts
```

| Layer | Location | Built by | Content |
|---|---|---|---|
| Bronze | `pharma_<env>.bronze` | PySpark notebook | raw CSV as Delta tables, all columns `string`, `_source_file`, `_loaded_at` |
| Silver | `pharma_<env>.silver` | dbt (views) | typing, renaming, cleaning, PII exclusion |
| Gold | `pharma_<env>.gold` | dbt (tables) | Kimball star schema: 7 dimensions, 4 facts |

Environments are separated by **catalog** (`pharma_dev`, `pharma_prod`), layers by **schema** — following Databricks Unity Catalog governance guidance ([ADR-0001](docs/adr/0001-catalog-per-environment.md)).

## Stack

| | |
|---|---|
| Platform | Databricks Free Edition, Unity Catalog, Delta Lake, Serverless SQL Warehouse |
| Transformation | dbt platform (Fusion engine), dbt_utils |
| Ingestion | PySpark notebook (`read_files`) |
| Version control | GitHub, feature branches + pull requests, Conventional Commits |

## Data model (Gold)

```mermaid
erDiagram
    DIM_PATIENT ||--o{ FCT_ENCOUNTER : ""
    DIM_PROVIDER ||--o{ FCT_ENCOUNTER : ""
    DIM_ORGANIZATION ||--o{ FCT_ENCOUNTER : ""
    DIM_PAYER ||--o{ FCT_ENCOUNTER : ""
    DIM_DATE ||--o{ FCT_ENCOUNTER : ""
    DIM_CODE ||--o{ FCT_ENCOUNTER : ""
    FCT_ENCOUNTER ||--o{ FCT_MEDICATION : ""
    FCT_ENCOUNTER ||--o{ FCT_PROCEDURE : ""
    FCT_ENCOUNTER ||--o{ FCT_CONDITION : ""
    DIM_CODE ||--o{ FCT_MEDICATION : ""
    DIM_CODE ||--o{ FCT_PROCEDURE : ""
    DIM_CODE ||--o{ FCT_CONDITION : ""
    DIM_PATIENT ||--o{ DIM_PATIENT_PAYER : ""
    DIM_PAYER ||--o{ DIM_PATIENT_PAYER : ""
```

| Model | Grain |
|---|---|
| `fct_encounter` | one visit |
| `fct_medication` | one medication order (split source rows aggregated) |
| `fct_procedure` | one procedure (provider/organization inherited from the encounter) |
| `fct_condition` | one diagnosis per patient and encounter |
| `dim_patient_payer` | one insurance period per patient (SCD Type 2) |
| `dim_code` | one code per code system (SNOMED-CT, RxNorm), canonical description |

## Data quality

Profiling of all source files is documented in [docs/data-profile.md](docs/data-profile.md). Highlights:

- **PII excluded by design** — SSN, passport, driver's license and street address never reach Silver; coordinates rounded to ~1 km.
- **Split medication orders** — 315 orders stored as two rows (first dispense + continuation) are aggregated to one order; `source_rows` keeps the audit trail.
- **Conflicting code descriptions** — 10+ codes with several descriptions resolved to a canonical one in `dim_code`.
- **Format cleanup** — digits in person names, ZIP+4 / missing leading zeros, double spaces — handled by reusable macros (`clean_name`, `clean_zip`, `clean_text`).
- **FAERS → RxNorm** — 96.7% of FAERS drug lines map exactly to RxNorm ingredients via RxNav; all 131 Synthea medication codes resolve (retired codes via RxNorm history).
- **Known issues documented as tests** — `severity: warn` tests make accepted anomalies visible instead of hiding them.

Tests: primary keys (`unique`, `not_null`), referential integrity (`relationships` on every fact foreign key), accepted values, grain checks (`unique_combination_of_columns`) and a singular SCD2 test (exactly one current coverage period per patient).

## Architecture decisions

| ADR | Decision |
|---|---|
| [0001](docs/adr/0001-catalog-per-environment.md) | Catalog per environment, medallion layers as schemas |
| [0002](docs/adr/0002-data-vault-in-silver.md) | Data Vault 2.0 in Silver, Kimball in Gold |
| [0003](docs/adr/0003-datavault4dbt-over-automatedv.md) | datavault4dbt as Data Vault package |
| [0004](docs/adr/0004-bronze-as-delta-tables.md) | Bronze as Delta tables loaded outside dbt |
| [0005](docs/adr/0005-dbt-development-environments.md) | dbt development in Studio IDE, local work via platform-connected VS Code |
| [0006](docs/adr/0006-star-schema-with-hash-keys.md) | Star schema with hash-based surrogate keys |
| [0007](docs/adr/0007-faers-quarterly-files.md) | FAERS quarterly ASCII files as pharmacovigilance source |
| [0008](docs/adr/0008-faers-raw-vault-design.md) | FAERS raw vault design (quarter as load date, hubs/links/satellites) |
| [0009](docs/adr/0009-rxnorm-mapping-via-rxnav.md) | RxNorm ingredient mapping via RxNav in the business vault |
| [0010](docs/adr/0010-disproportionality-signals.md) | Pharmacovigilance signals with disproportionality analysis (PRR, ROR) |

## Run it

1. **Databricks:** run `setup/00_create_catalogs.sql`; upload Synthea CSVs to `/Volumes/pharma_<env>/bronze/landing/synthea/`.
2. **Bronze:** run `ingestion/01_load_synthea_bronze` (widget `env` = `dev` | `prod`), then `setup/01_check_synthea_bronze.sql`.
   FAERS: `ingestion/02_load_faers_bronze` (widgets `env`, `quarters`), then `setup/02_check_faers_bronze.sql`.
   RxNorm: `ingestion/03_load_rxnav_bronze` (widgets `env`, `min_reports`, `refresh`), then `setup/03_check_rxnav_bronze.sql`.
3. **dbt:** connection catalog `pharma_<env>`, then
   ```bash
   dbt deps
   dbt build
   ```
4. **Checks:** setup/04_check_pharmacovigilance.sql after dbt build.

## Project structure

```
├── ingestion/            # PySpark: landing volume → bronze Delta tables
├── setup/                # catalogs, schemas, volumes, reconciliation queries
├── models/
│   ├── staging/          # silver: stg_synthea__*, stg_faers__*, stg_rxnav__*
│   ├── raw_vault/        # silver: hubs, links, satellites (datavault4dbt)
│   ├── business_vault/   # silver: soft rules (RxNorm mapping)
│   └── marts/
│       ├── core/         # gold: dimensions
│       ├── clinical/     # gold: facts
│       └── pharmacovigilance/  # gold: ingredient x reaction signals
├── macros/               # text cleaning, FAERS dates, generate_schema_name
├── tests/                # singular tests
└── docs/                 # data profile, ADRs
```

## Roadmap

- [x] Bronze ingestion with row-count reconciliation
- [x] Silver staging with data quality handling
- [x] Gold Kimball star schema (7 dimensions, 4 facts)
- [x] FAERS bronze ingestion (quarterly ASCII files, 2024Q1–Q2)
- [x] Data Vault 2.0 in Silver on FAERS (datavault4dbt), quarterly loads with satellite history
- [x] Business vault: drug mapping to RxNorm (RxNav)
- [x] Pharmacovigilance mart: disproportionality signals (PRR, ROR) linked to Synthea prescriptions
- [ ] Production job, source freshness, CI on pull requests

## License

MIT
