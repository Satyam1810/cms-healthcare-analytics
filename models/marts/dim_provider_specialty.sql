-- dim_provider_specialty.sql
-- Purpose : Specialty-level dimension table for Power BI slicers/filters.
--           Gives analysts a clean lookup for specialty benchmarks,
--           anomaly rates, and volume tiers.
-- Grain   : One row per provider_specialty.

with specialty_data as (

    select * from {{ ref('stg_specialty_summary') }}

),

national_level as (

    select
        provider_specialty,

        sum(provider_count)                         as national_provider_count,
        sum(total_services)                         as national_total_services,
        sum(total_beneficiaries)                    as national_total_beneficiaries,

        round(avg(avg_charge_per_service), 2)       as national_avg_charge,
        round(avg(avg_payment_per_service), 2)      as national_avg_payment,
        round(avg(avg_payment_rate_pct), 2)         as national_avg_payment_rate_pct,

        sum(negative_payment_count)                 as total_negative_payment_anomalies,
        sum(payment_exceeds_charge_count)           as total_payment_exceeds_charge_anomalies,

        -- Anomaly rate per specialty — useful for data governance reporting
        round(
            (sum(negative_payment_count) +
             sum(payment_exceeds_charge_count)) * 100.0
            / nullif(sum(provider_count), 0)
        , 2)                                        as anomaly_rate_per_100_providers,

        -- Volume classification for Power BI colour-coding
        case
            when sum(total_services) >= 1000000 then 'High Volume'
            when sum(total_services) >= 100000  then 'Medium Volume'
            else                                     'Low Volume'
        end                                         as volume_tier

    from specialty_data
    group by provider_specialty

)

select * from national_level
