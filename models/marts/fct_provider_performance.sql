-- fct_provider_performance.sql
-- Purpose : Final provider-level performance fact table for Power BI.
--           Rolls up all service lines per provider with KPIs,
--           anomaly flags, and percentile rankings.
-- Grain   : One row per NPI (individual provider).
-- Target  : Materialised as TABLE in marts schema for fast BI queries.

with providers as (

    select * from {{ ref('stg_cms_providers') }}

),

provider_rollup as (

    select
        npi,
        provider_last_name,
        provider_first_name,
        credentials,
        provider_specialty,
        entity_type,
        provider_state,

        -- Volume KPIs
        count(distinct hcpcs_code)                  as distinct_procedures,
        sum(service_count)                           as total_services,
        sum(unique_beneficiaries)                    as total_beneficiaries,

        -- Financial KPIs
        round(avg(avg_submitted_charge),  2)         as avg_submitted_charge,
        round(avg(avg_medicare_payment),  2)         as avg_medicare_payment,
        round(avg(payment_rate_pct),      2)         as avg_payment_rate_pct,
        round(sum(avg_medicare_payment
                  * service_count), 2)               as est_total_medicare_reimbursement,

        -- Anomaly counts (data quality layer)
        sum(case when flag_negative_payment       then 1 else 0 end) as negative_payment_flags,
        sum(case when flag_payment_exceeds_charge then 1 else 0 end) as payment_exceeds_charge_flags,
        case
            when sum(case when flag_negative_payment       then 1 else 0 end) > 0
              or sum(case when flag_payment_exceeds_charge then 1 else 0 end) > 0
            then true else false
        end as has_anomaly_flag

    from providers
    group by
        npi, provider_last_name, provider_first_name,
        credentials, provider_specialty, entity_type, provider_state

),

with_rankings as (

    select
        *,

        -- Percentile rank within specialty — for benchmarking KPIs
        round(
            percent_rank() over (
                partition by provider_specialty
                order by total_services asc
            ) * 100
        , 0) as service_volume_pct_rank,

        round(
            percent_rank() over (
                partition by provider_specialty
                order by avg_payment_rate_pct asc
            ) * 100
        , 0) as payment_rate_pct_rank,

        -- Performance tier based on payment rate vs specialty average
        case
            when avg_payment_rate_pct >= avg(avg_payment_rate_pct)
                    over (partition by provider_specialty) * 1.10
            then 'Above Average'
            when avg_payment_rate_pct <= avg(avg_payment_rate_pct)
                    over (partition by provider_specialty) * 0.90
            then 'Below Average'
            else 'Within Range'
        end as performance_tier

    from provider_rollup

)

select * from with_rankings
