-- provider_anomaly_deep_dive.sql
-- Purpose : Ad hoc analysis — identify providers with the highest anomaly
--           concentration within each specialty for governance review.
--           Run this in Snowflake directly (not a dbt model).
-- Business question answered:
--   "Which provider specialties have the most payment integrity issues,
--    and who are the outlier providers driving them?"

with anomaly_providers as (

    select
        npi,
        provider_last_name,
        provider_first_name,
        provider_specialty,
        provider_state,
        negative_payment_flags,
        payment_exceeds_charge_flags,
        negative_payment_flags + payment_exceeds_charge_flags as total_anomaly_flags,
        avg_payment_rate_pct,
        total_services,
        performance_tier

    from {{ ref('fct_provider_performance') }}
    where has_anomaly_flag = true

),

specialty_anomaly_rate as (

    select
        provider_specialty,
        count(*)                                    as anomaly_provider_count,
        sum(total_anomaly_flags)                    as total_flags,
        round(avg(avg_payment_rate_pct), 2)         as avg_payment_rate_anomalous,
        max(total_anomaly_flags)                    as max_flags_single_provider

    from anomaly_providers
    group by provider_specialty

),

ranked as (

    select
        *,
        row_number() over (order by total_flags desc) as rank_by_flags
    from specialty_anomaly_rate

)

select *
from ranked
where rank_by_flags <= 20
order by rank_by_flags
