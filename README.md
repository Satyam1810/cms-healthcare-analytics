# CMS Healthcare Provider Analytics — dbt + Snowflake + Power BI

An end-to-end modern analytics pipeline built on the **dbt + Snowflake + Power BI** stack,
analysing 2M+ CMS Medicare provider records to surface payment anomalies,
specialty performance benchmarks, and operational insights for a fictional
healthcare analytics team.

---

## Business Problem

CMS Medicare data contains millions of provider-level records with no structured
performance visibility. This project answers three operational questions:

1. **Which provider specialties show the highest payment anomaly rates?**
2. **How does an individual provider's payment rate compare against their specialty benchmark?**
3. **Which providers have data integrity flags that should be reviewed before reporting?**

---

## Architecture

```
data.cms.gov (public)
      │
      ▼
Snowflake (HEALTHCARE_ANALYTICS.CMS_DATA)    ← raw load via COPY INTO
      │
      ▼
dbt Core — transformation & testing layer
      │
      ├── models/staging/
      │     ├── stg_cms_providers.sql        ← clean, validate, flag anomalies
      │     └── stg_specialty_summary.sql    ← pre-aggregate by specialty + state
      │
      └── models/marts/
            ├── fct_provider_performance.sql ← provider KPIs + percentile ranks
            └── dim_provider_specialty.sql   ← specialty benchmarks + volume tier
      │
      ▼
Power BI (live Snowflake connection)          ← 4-page operational dashboard
```

---

## Tech Stack

| Layer | Tool |
|---|---|
| Data Warehouse | Snowflake (Virtual Warehouse, COPY INTO, Time Travel) |
| Transformation | dbt Core 1.7+ (models, tests, macros, documentation) |
| Language | SQL (Snowflake dialect), YAML |
| Visualisation | Power BI (live Snowflake connection, DAX measures) |
| Version Control | Git + GitHub |
| Data Source | CMS Medicare Physician & Other Practitioners (data.cms.gov) |

---

## DBT Project Structure

```
cms_analytics_dbt/
├── dbt_project.yml               # project config + materialisation settings
├── profiles.yml                  # Snowflake connection template
├── models/
│   ├── staging/
│   │   ├── _sources.yml          # source declaration + source-level tests
│   │   ├── _schema.yml           # staging model tests + column docs
│   │   ├── stg_cms_providers.sql # clean raw data, add quality flags
│   │   └── stg_specialty_summary.sql # pre-aggregate by specialty + state
│   └── marts/
│       ├── _schema.yml           # mart-level tests (unique, not_null, accepted_values)
│       ├── fct_provider_performance.sql # provider KPIs, rankings, anomaly flags
│       └── dim_provider_specialty.sql   # specialty dimension for Power BI slicers
├── analyses/
│   └── provider_anomaly_deep_dive.sql   # ad hoc: top specialties by anomaly rate
├── macros/
│   └── test_is_positive.sql      # custom generic test for numeric columns
└── tests/                        # singular tests directory
```

---

## Data Quality Approach

This project implements a **three-layer validation strategy** — a core principle of
governed analytics environments:

### Layer 1 — Source tests (`_sources.yml`)
Tests run against the raw Snowflake table before any transformation:
- `not_null` on NPI, provider_type, charge and payment amounts

### Layer 2 — Staging flags (`stg_cms_providers.sql`)
Business logic flags added as columns, not filters, so anomalies are
**visible and auditable** in downstream models:
- `flag_negative_payment` — payment amount < 0
- `flag_payment_exceeds_charge` — Medicare paid more than submitted charge
- `flag_null_npi` — missing provider identifier

### Layer 3 — Mart tests (`_schema.yml`)
Schema tests on final output tables before Power BI consumption:
- `unique` + `not_null` on primary keys
- `accepted_values` on categorical columns (performance_tier, volume_tier)
- Custom `is_positive` macro test on service_count

```bash
# Run all tests
dbt test

# Run tests on marts only
dbt test --select marts

# Run tests and show failures
dbt test --store-failures
```

---

## Key Findings

> *(Update with your actual findings after running the pipeline)*

1. **[Finding 1]** — e.g. Top 3 specialties by anomaly rate account for X% of all flags
2. **[Finding 2]** — e.g. Providers in Y specialty show payment rates 15% above national average
3. **[Finding 3]** — e.g. Z% of providers have at least one payment integrity flag

---

## How to Run This Project

### Prerequisites
- Python 3.8+
- Snowflake free trial account (snowflake.com/free-trial)
- CMS dataset loaded into Snowflake (see `/docs/data_loading.md`)

### 1. Install dbt
```bash
pip install dbt-snowflake
dbt --version   # verify install
```

### 2. Configure connection
```bash
# Copy profiles.yml to your dbt home directory
cp profiles.yml ~/.dbt/profiles.yml

# Edit with your Snowflake credentials
nano ~/.dbt/profiles.yml
```

### 3. Test connection
```bash
cd cms_analytics_dbt
dbt debug   # should show "All checks passed"
```

### 4. Run the pipeline
```bash
# Run all models in dependency order
dbt run

# Run staging only
dbt run --select staging

# Run marts only (after staging)
dbt run --select marts
```

### 5. Run tests
```bash
dbt test
```

### 6. Generate documentation
```bash
dbt docs generate
dbt docs serve   # opens interactive docs at localhost:8080
```

---

## Power BI Dashboard

The Power BI `.pbix` file connects live to the Snowflake mart tables:
- **Page 1:** Executive Summary — provider count, avg payment rate, anomaly flag KPIs
- **Page 2:** Specialty Performance — benchmarks, volume tiers, payment rate distribution
- **Page 3:** Anomaly Flags — providers with payment integrity issues, filterable by state
- **Page 4:** Provider Drill-through — individual provider scorecard with specialty rank

---

## DBT Concepts Demonstrated

| Concept | Where Used |
|---|---|
| Sources | `_sources.yml` — declares raw Snowflake table |
| Staging models | `stg_cms_providers.sql` — clean + validate |
| Mart models | `fct_` and `dim_` — analytics-ready output |
| `ref()` function | All models reference upstream models by name |
| `source()` function | Staging models reference declared sources |
| Schema tests | `not_null`, `unique`, `accepted_values` across all layers |
| Custom macro test | `test_is_positive.sql` — reusable numeric validation |
| Materialisation | Staging = `view`, Marts = `table` |
| Documentation | Column-level descriptions in all `_schema.yml` files |
| Analyses | Ad hoc SQL using `ref()` for governance deep dive |

---

## Author

**Satyam Deotarse**
Data Analyst | Power BI | Snowflake | dbt | SQL | Python

[linkedin.com/in/satyam-deotarse](https://linkedin.com/in/satyam-deotarse) |
[github.com/Satyam1810](https://github.com/Satyam1810)
