-- stg_specialty_summary.sql
-- Purpose : Pre-aggregate provider data at the specialty level.
--           Feeds both the dimension and fact mart models.
-- Grain   : One row per provider_specialty.

with providers as (

    select * from {{ ref('stg_cms_providers') }}

),

aggregated as (

    select
        provider_specialty,
        provider_state,

        count(distinct npi)                         as provider_count,
        sum(service_count)                          as total_services,
        sum(unique_beneficiaries)                   as total_beneficiaries,

        round(avg(avg_submitted_charge), 2)         as avg_charge_per_service,
        round(avg(avg_medicare_payment), 2)         as avg_payment_per_service,
        round(avg(payment_rate_pct), 2)             as avg_payment_rate_pct,

        -- Anomaly aggregates
        sum(case when flag_negative_payment      then 1 else 0 end) as negative_payment_count,
        sum(case when flag_payment_exceeds_charge then 1 else 0 end) as payment_exceeds_charge_count,

        -- High-volume flag: specialties in top 25% by service count
        case
            when sum(service_count) >= percentile_cont(0.75)
                    within group (order by sum(service_count))
                    over ()
            then true else false
        end as is_high_volume_specialty

    from providers
    group by
        provider_specialty,
        provider_state

)

select * from aggregated
