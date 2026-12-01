
-- ============================================================
-- 10_temporal_demand_analysis.sql
-- Business question:
-- How does hourly taxi demand differ between weekdays
-- and weekends?
-- ============================================================

WITH observed_dates AS (
    SELECT DISTINCT
        pickup_datetime::date AS pickup_date,
        EXTRACT(ISODOW FROM pickup_datetime) IN (6, 7) AS is_weekend
    FROM dwh.fact_trips
    WHERE pickup_datetime IS NOT NULL
),

date_counts AS (
    SELECT
        is_weekend,
        COUNT(*) AS observed_days
    FROM observed_dates
    GROUP BY is_weekend
),

hourly_counts AS (
    SELECT
        EXTRACT(ISODOW FROM pickup_datetime) IN (6, 7) AS is_weekend,
        EXTRACT(HOUR FROM pickup_datetime)::integer AS pickup_hour,
        COUNT(*) AS trip_count
    FROM dwh.fact_trips
    WHERE pickup_datetime IS NOT NULL
    GROUP BY 1, 2
),

day_types AS (
    SELECT DISTINCT is_weekend
    FROM observed_dates
),

hour_grid AS (
    SELECT
        d.is_weekend,
        h.pickup_hour
    FROM day_types d
    CROSS JOIN generate_series(0, 23) AS h(pickup_hour)
)

SELECT
    CASE
        WHEN g.is_weekend THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    g.pickup_hour,
    dc.observed_days,
    COALESCE(hc.trip_count, 0) AS total_trips,
    ROUND(
        COALESCE(hc.trip_count, 0)::numeric / dc.observed_days,
        2
    ) AS avg_trips_per_day,
    ROUND(
        100.0 * COALESCE(hc.trip_count, 0)
        / SUM(COALESCE(hc.trip_count, 0)) OVER (
            PARTITION BY g.is_weekend
        ),
        2
    ) AS demand_share_pct
FROM hour_grid g
JOIN date_counts dc
    ON g.is_weekend = dc.is_weekend
LEFT JOIN hourly_counts hc
    ON g.is_weekend = hc.is_weekend
    AND g.pickup_hour = hc.pickup_hour
ORDER BY
    g.is_weekend,
    g.pickup_hour;
