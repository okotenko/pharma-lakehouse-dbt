# Data guide: what's in this repo and how it fits together

A short orientation for anyone opening the project: which data, why these sources, how they connect, and what you can ask the gold layer.
Details: [data-profile.md](data-profile.md) (profiling, data quality), [ADRs](adr/) (decisions).

## The question

> Which drugs prescribed to a patient population show safety signals in real-world adverse event reports?

Answering it needs two kinds of data that never share a patient: **clinical records** (who takes what) and **spontaneous safety reports** (what went wrong, with which drug).
They meet on one key: the **RxNorm ingredient**.

## Sources

| Source | What it is | Volume (this repo) | Format | Model |
|---|---|---|---|---|
| [Synthea](https://synthetichealth.github.io/synthea/) | Synthetic patient records (Massachusetts): patients, encounters, medications, diagnoses, procedures, insurance | ~1,200 patients, 53k encounters, 43k medication rows | CSV export, 16 files | Kimball star schema (gold) |
| [FDA FAERS](https://fis.fda.gov/extensions/FPD-QDE-FAERS/FPD-QDE-FAERS.html) | Real adverse event reports sent to the FDA by manufacturers, clinicians and patients | 2024Q1–Q2: 767,774 cases, ~3.6M drug lines | Quarterly ASCII files, 7 tables, `$`-separated | Data Vault 2.0 (silver) |
| [NLM RxNav](https://lhncbc.nlm.nih.gov/RxNav/) | REST API over RxNorm, the US drug terminology | 8,142 lookups (8,011 FAERS names, 131 Synthea codes) | JSON → Delta table | Raw vault (hub/sat) + business vault (link) |

Synthea is synthetic: exposure numbers describe a simulated population, not real prescriptions. FAERS is real, but reports do not prove causality.

## Vocabulary

| Term | Meaning | Where it appears |
|---|---|---|
| **RxNorm / RxCUI** | US drug terminology; every concept has an id (RxCUI) and a term type (TTY) | `ingredient_rxcui`, `medication_code` |
| **IN** | Ingredient, e.g. *amoxicillin* — the join key of this project | `dim_ingredient` |
| **PIN / BN** | Precise ingredient (salt form, *hydrocodone bitartrate*) / brand name (*Humira*) — resolved to IN | RxNav lookup |
| **SCD / SBD** | Clinical / branded drug with strength and form (*Amoxicillin 250 MG Oral Capsule*) — what Synthea stores | `stg_synthea__medications.medication_code` |
| **MedDRA PT** | Preferred term for an adverse reaction (*NAUSEA*, *RASH*) | `dim_reaction.reaction_pt` |
| **caseid / caseversion / primaryid** | FAERS case, its version, and the id of one version (caseid + version) | `hub_faers_case`, `sat_faers_case` |
| **Drug role** | PS primary suspect, SS secondary suspect, C concomitant, I interacting | `sat_faers_case_drug.drug_role` |
| **PRR / ROR** | Disproportionality ratios: how much more often a reaction is reported with a drug than with all others | `fct_ingredient_reaction_signal` |

## How the sources connect

```mermaid
flowchart LR
    subgraph synthea[Synthea · Kimball]
        med[fct_medication<br/>RxNorm SCD/SBD code]
        pat[dim_patient]
    end
    subgraph rxnav[RxNav]
        lk[rxnav_ingredient_lookup]
    end
    subgraph faers[FAERS · Data Vault]
        drug[hub_drug<br/>free-text name]
        case[hub_faers_case]
        reac[hub_reaction<br/>MedDRA PT]
    end
    ing((dim_ingredient<br/>RxNorm IN))

    pat --- med
    med -->|bridge_medication_ingredient| ing
    lk -.->|code → IN| med
    lk -.->|name → IN| drug
    drug -->|link_drug_ingredient<br/>business vault| ing
    case --- drug
    case --- reac
    ing --> sig[fct_ingredient_reaction_signal]
    reac --> sig
```

- **Synthea → ingredient:** each medication code (SCD/SBD) is resolved to its ingredients by RxNav (`related?tty=IN`). Combination products give several ingredients → `bridge_medication_ingredient` (many-to-many). Retired codes are resolved via RxNorm history.
- **FAERS → ingredient:** `drug_bk` = active ingredient text (`prod_ai`), fallback drug name. It is split on `\` (combination products), each component is matched by RxNav: exact/normalized first (ignores salt forms and word order), approximate as fallback. Result: `link_drug_ingredient` with the match method in `sat_drug_ingredient`.
- **No patient-level link.** Synthea patients and FAERS cases are different people; the sources meet only at ingredient level.

### Example: one drug through all layers

| Step | Synthea | FAERS |
|---|---|---|
| Source | an amoxicillin medication code (SCD: ingredient + strength + form) | drug line `prod_ai = AMOXICILLIN\CLAVULANATE POTASSIUM` |
| Silver | `stg_synthea__medications` | `stg_faers__drug` → `hub_drug` (`AMOXICILLIN\CLAVULANATE POTASSIUM`) |
| Mapping | RxNav: SCD → IN *amoxicillin* | split → `AMOXICILLIN`, `CLAVULANATE POTASSIUM` → IN *amoxicillin*, IN *clavulanate* (salt ignored) |
| Gold | `bridge_medication_ingredient` → `dim_ingredient` | `link_drug_ingredient` → `fct_ingredient_reaction_signal` |
| Result | 324 Synthea patients exposed to amoxicillin | amoxicillin × RASH: 251 cases, PRR 3.2 → signal |

## Layers and lineage

| Layer | Schema | Synthea | FAERS | RxNav |
|---|---|---|---|---|
| Bronze | `bronze` | `synthea_*` (all strings) | `faers_*` (per `_quarter`) | `rxnav_ingredient_lookup` |
| Staging | `silver` | `stg_synthea__*` (views) | `stg_faers__*` (tables; latest case version per quarter) | `stg_rxnav__*` |
| Raw vault | `silver` | — | hubs case/drug/reaction, links case–drug, case–reaction, satellites | `hub_ingredient`, `sat_ingredient` |
| Business vault | `silver` | — | `bv_drug_component`, `link_drug_ingredient`, `sat_drug_ingredient` | (mapping rule) |
| Gold | `gold` | 7 dimensions, 4 facts | `dim_reaction`, `fct_ingredient_reaction_signal` | `dim_ingredient`, `bridge_medication_ingredient` |
| Reports | `gold` | — | `rpt_faers_rxnorm_match_rate`, `rpt_synthea_ingredient_signals` | |

Load order: `ingestion/01` (Synthea) → `02` (FAERS) → `03` (RxNav, needs both) → `dbt build` → `setup/04_check_pharmacovigilance.sql`.

## Grain of the main models

| Model | One row per |
|---|---|
| `fct_medication` | Synthea medication order (patient × encounter × code × start) |
| `hub_faers_case` | FAERS case (`caseid`), across all versions |
| `sat_faers_case` | case × load (quarter) in which its attributes changed |
| `link_faers_case_drug` | case × drug × `drug_seq` |
| `link_drug_ingredient` | FAERS drug name × RxNorm ingredient |
| `dim_ingredient` | RxNorm ingredient (IN) |
| `fct_ingredient_reaction_signal` | ingredient × MedDRA PT with ≥ 3 cases |
| `rpt_synthea_ingredient_signals` | Synthea-prescribed ingredient × top-10 signal |

## Questions the gold layer answers

```sql
-- Top signals for drugs taken by Synthea patients
select * from gold.rpt_synthea_ingredient_signals order by patients_exposed desc, signal_rank;

-- All signals for one ingredient
select r.reaction_pt, s.n_drug_event, s.prr, s.ror_ci_lower
from gold.fct_ingredient_reaction_signal s
join gold.dim_ingredient i using (ingredient_key)
join gold.dim_reaction r using (reaction_key)
where i.ingredient_name = 'ibuprofen' and s.is_signal
order by s.n_drug_event desc;

-- Synthea patients on drugs with a kidney signal
select i.ingredient_name, count(distinct f.patient_key) as patients
from gold.fct_medication f
join gold.bridge_medication_ingredient b using (medication_code_key)
join gold.dim_ingredient i using (ingredient_key)
join gold.fct_ingredient_reaction_signal s using (ingredient_key)
join gold.dim_reaction r using (reaction_key)
where s.is_signal and r.reaction_pt = 'ACUTE KIDNEY INJURY'
group by 1 order by 2 desc;
```

## FAQ

**Why two modeling styles?** Synthea is a static snapshot with clear dimensions → Kimball. FAERS arrives in quarterly batches where the same case changes version → Data Vault keeps every change insert-only (ADR-0002, ADR-0008).

**Why FAERS files and not the openFDA API?** The API returns only the latest version of a report; the quarterly files contain every published version, which gives real satellite history (ADR-0007).

**Why ingredient level?** Brand names, salt forms and combination products would split counts of the same substance; Synthea codes are strength-specific. The ingredient is the common denominator (ADR-0009).

**Why is the load date the quarter start?** Both quarters were loaded in one run; `_loaded_at` would not reflect publication order. `ldts` = quarter start makes history and reloads deterministic (ADR-0008).

**Are 67% of pairs really signals?** Evans criteria are a screening filter and permissive on FAERS. Rare reactions in multi-drug cases and stimulated reporting produce extreme ratios; reports rank by case count. Administrative terms (*DRUG INEFFECTIVE*, *PRODUCT USE IN UNAPPROVED INDICATION*) are not adverse reactions and are candidates for exclusion (ADR-0010).

**Why are approximate RxNorm matches excluded from signals?** They cover only 2.1% of drug lines and can be wrong; they stay in the vault with their match method and score (`pv_include_approximate_matches`).

## Limitations

- Two FAERS quarters; no deduplication of the same case reported by several manufacturers.
- Links are insert-only: a drug or reaction removed in a later case version still counts.
- Drug names below 3 reports (0.8% of drug lines) are not mapped.
- Synthea exposure is simulated; FAERS has no denominator, so signals are reporting associations, not risks.
