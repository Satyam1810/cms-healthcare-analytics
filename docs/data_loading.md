# Data Loading Guide — CMS Medicare Dataset into Snowflake

## Step 1: Download the Dataset
1. Go to: https://data.cms.gov/provider-summary-by-type-of-service/medicare-physician-other-practitioners/medicare-physician-other-practitioners-by-provider
2. Click **Export** → **CSV** (file is ~500MB, ~9M rows)
3. Save as `cms_providers.csv`

## Step 2: Create Snowflake Objects

```sql
-- Run in Snowflake Worksheet

-- Database + schema
CREATE DATABASE IF NOT EXISTS HEALTHCARE_ANALYTICS;
CREATE SCHEMA  IF NOT EXISTS HEALTHCARE_ANALYTICS.CMS_DATA;

USE DATABASE HEALTHCARE_ANALYTICS;
USE SCHEMA   CMS_DATA;

-- Raw table
CREATE OR REPLACE TABLE cms_providers (
    npi                             VARCHAR(10),
    nppes_provider_last_org_name    VARCHAR(100),
    nppes_provider_first_name       VARCHAR(50),
    nppes_credentials               VARCHAR(50),
    nppes_provider_gender           VARCHAR(1),
    nppes_entity_code               VARCHAR(1),
    nppes_provider_street1          VARCHAR(100),
    nppes_provider_city             VARCHAR(50),
    nppes_provider_zip              VARCHAR(20),
    nppes_provider_state            VARCHAR(2),
    nppes_provider_country          VARCHAR(2),
    provider_type                   VARCHAR(100),
    medicare_participation_indicator VARCHAR(1),
    place_of_service                VARCHAR(1),
    hcpcs_code                      VARCHAR(10),
    hcpcs_description               VARCHAR(256),
    hcpcs_drug_indicator            VARCHAR(1),
    line_srvc_cnt                   NUMBER(18,2),
    bene_unique_cnt                 NUMBER(18,2),
    bene_day_srvc_cnt               NUMBER(18,2),
    average_medicare_allowed_amt    NUMBER(18,2),
    average_submitted_chrg_amt      NUMBER(18,2),
    average_medicare_payment_amt    NUMBER(18,2),
    average_medicare_standardized_amt NUMBER(18,2)
);
```

## Step 3: Create a Stage and Load

```sql
-- Create an internal stage
CREATE OR REPLACE STAGE cms_stage
    FILE_FORMAT = (
        TYPE = 'CSV'
        FIELD_OPTIONALLY_ENCLOSED_BY = '"'
        SKIP_HEADER = 1
        NULL_IF = ('NULL', 'null', '')
        EMPTY_FIELD_AS_NULL = TRUE
    );

-- Upload your CSV via SnowSQL CLI:
-- PUT file:///path/to/cms_providers.csv @cms_stage;

-- Or use Snowflake Web UI:
-- Databases → HEALTHCARE_ANALYTICS → CMS_DATA → Stages → cms_stage → Upload files

-- Load into table
COPY INTO cms_providers
FROM @cms_stage/cms_providers.csv
FILE_FORMAT = (
    TYPE = 'CSV'
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    SKIP_HEADER = 1
    NULL_IF = ('NULL', 'null', '')
)
ON_ERROR = 'CONTINUE';   -- skip bad rows, log errors

-- Verify load
SELECT COUNT(*) FROM cms_providers;          -- expect ~9M rows
SELECT COUNT(DISTINCT npi) FROM cms_providers; -- expect ~1M+ providers
```

## Step 4: Quick Validation Before Running dbt

```sql
-- Run these checks BEFORE dbt run
-- These mirror the source tests in _sources.yml

SELECT
    COUNT(*)                                                    AS total_rows,
    COUNT(CASE WHEN npi IS NULL THEN 1 END)                    AS null_npi_count,
    COUNT(CASE WHEN average_medicare_payment_amt < 0 THEN 1 END) AS negative_payment_count,
    COUNT(CASE WHEN average_submitted_chrg_amt IS NULL THEN 1 END) AS null_charge_count,
    COUNT(CASE WHEN line_srvc_cnt = 0 THEN 1 END)             AS zero_service_count
FROM cms_providers;
```
