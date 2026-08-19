-- stg_cms_providers.sql
-- Purpose : Clean and standardise raw CMS provider records.
--           Apply business logic: remove nulls, fix casing,
--           flag anomalous payment records before they reach marts.
-- Grain   : One row per NPI + HCPCS procedure code combination.

with source as (

    select * from {{ source('cms_raw', 'cms_providers') }}

),

cleaned as (

    select
        -- Provider identifiers
        npi,
        upper(trim(nppes_provider_last_org_name))   as provider_last_name,
        upper(trim(nppes_provider_first_name))       as provider_first_name,
        upper(trim(nppes_credentials))               as credentials,
        upper(trim(provider_type))                   as provider_specialty,
        upper(trim(nppes_entity_code))               as entity_type,   -- I=Individual, O=Org

        -- Geography
        upper(trim(nppes_provider_state))            as provider_state,
        upper(trim(nppes_provider_country))          as provider_country,

        -- Service detail
        upper(trim(hcpcs_code))                      as hcpcs_code,
        trim(hcpcs_description)                      as hcpcs_description,
        upper(trim(hcpcs_drug_indicator))            as is_drug_service,

        -- Volume & financials (cast to ensure correct types)
        cast(line_srvc_cnt          as integer)      as service_count,
        cast(bene_unique_cnt        as integer)      as unique_beneficiaries,
        cast(bene_day_srvc_cnt      as integer)      as beneficiary_service_days,

        round(cast(average_submitted_chrg_amt   as float), 2) as avg_submitted_charge,
        round(cast(average_medicare_payment_amt as float), 2) as avg_medicare_payment,
        round(cast(average_medicare_standardized_amt as float), 2) as avg_standardized_payment,

        -- Derived: payment rate % — how much of the submitted charge Medicare paid
        case
            when cast(average_submitted_chrg_amt as float) > 0
            then round(
                    cast(average_medicare_payment_amt as float) /
                    cast(average_submitted_chrg_amt   as float) * 100
                 , 2)
            else null
        end as payment_rate_pct,

        -- Data quality flags (used in mart-layer validation)
        case
            when cast(average_medicare_payment_amt as float) < 0
            then true else false
        end as flag_negative_payment,

        case
            when cast(average_medicare_payment_amt as float) >
                 cast(average_submitted_chrg_amt   as float)
            then true else false
        end as flag_payment_exceeds_charge,

        case
            when npi is null or trim(npi) = ''
            then true else false
        end as flag_null_npi

    from source

),

-- Exclude records that fail critical quality checks
validated as (

    select *
    from cleaned
    where
        flag_null_npi        = false
        and provider_state   is not null
        and service_count    > 0

)

select * from validated
