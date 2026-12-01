CREATE SCHEMA IF NOT EXISTS analytics;
-- ============================================================
-- 1. Daily trip performance
-- Q: How do trip volume and financial metrics change day by day?
-- ============================================================

CREATE OR REPLACE VIEW analytics.v_daily_trip_performance AS
SELECT
    f.pickup_datetime::date AS pickup_date,

    COUNT(*) AS trip_count,

    SUM(f.total_amount) AS total_amount_sum,
    SUM(f.fare_amount) AS fare_amount_sum,
    SUM(f.tip_amount) AS tip_amount_sum,

    AVG(f.total_amount) AS avg_total_amount,
    AVG(f.fare_amount) AS avg_fare_amount,
    AVG(f.trip_distance) AS avg_trip_distance,
    AVG(f.trip_duration_minutes) AS avg_trip_duration_minutes,

    COUNT(*) FILTER (
        WHERE f.is_negative_duration IS TRUE
    ) AS negative_duration_count,

    COUNT(*) FILTER (
        WHERE f.is_zero_distance IS TRUE
    ) AS zero_distance_count,

    COUNT(*) FILTER (
        WHERE f.is_negative_fare IS TRUE
    ) AS negative_fare_count,

    COUNT(*) FILTER (
        WHERE f.is_negative_total IS TRUE
    ) AS negative_total_count,

    COUNT(*) FILTER (
        WHERE f.has_missing_critical_fields IS TRUE
    ) AS missing_critical_fields_count

FROM dwh.fact_trips f
GROUP BY f.pickup_datetime::date;


-- ============================================================
-- 2. Hourly trip demand
-- Q: How does trip demand vary by weekday and hour?
-- ============================================================

CREATE OR REPLACE VIEW analytics.v_hourly_trip_demand AS
SELECT
    EXTRACT(ISODOW FROM f.pickup_datetime)::smallint
        AS weekday_iso,

    TO_CHAR(f.pickup_datetime, 'FMDay')
        AS weekday_name,

    EXTRACT(ISODOW FROM f.pickup_datetime) IN (6, 7)
        AS is_weekend,

    EXTRACT(HOUR FROM f.pickup_datetime)::smallint
        AS pickup_hour,

    COUNT(*) AS trip_count,

    AVG(f.total_amount) AS avg_total_amount,
    AVG(f.fare_amount) AS avg_fare_amount,
    AVG(f.trip_distance) AS avg_trip_distance,
    AVG(f.trip_duration_minutes) AS avg_trip_duration_minutes,

    SUM(f.total_amount) AS total_amount_sum,
    SUM(f.tip_amount) AS tip_amount_sum

FROM dwh.fact_trips f
GROUP BY
    EXTRACT(ISODOW FROM f.pickup_datetime),
    TO_CHAR(f.pickup_datetime, 'FMDay'),
    EXTRACT(ISODOW FROM f.pickup_datetime) IN (6, 7),
    EXTRACT(HOUR FROM f.pickup_datetime);


-- ============================================================
-- 3. Pickup location performance
-- Q: Which pickup zones generate the highest trip volumes?
-- ============================================================

CREATE OR REPLACE VIEW analytics.v_location_performance AS
SELECT
    COALESCE(l.borough, 'Unknown') AS pickup_borough,
    COALESCE(l.zone_name, 'Unknown') AS pickup_zone,
    COALESCE(l.service_zone, 'Unknown') AS service_zone,

    COUNT(*) AS trip_count,

    SUM(f.total_amount) AS total_amount_sum,
    SUM(f.fare_amount) AS fare_amount_sum,
    SUM(f.tip_amount) AS tip_amount_sum,

    AVG(f.total_amount) AS avg_total_amount,
    AVG(f.fare_amount) AS avg_fare_amount,
    AVG(f.trip_distance) AS avg_trip_distance,
    AVG(f.trip_duration_minutes) AS avg_trip_duration_minutes,

    COUNT(*) FILTER (
        WHERE f.is_negative_duration IS TRUE
    ) AS negative_duration_count,

    COUNT(*) FILTER (
        WHERE f.is_zero_distance IS TRUE
    ) AS zero_distance_count,

    COUNT(*) FILTER (
        WHERE f.is_negative_fare IS TRUE
    ) AS negative_fare_count,

    COUNT(*) FILTER (
        WHERE f.is_negative_total IS TRUE
    ) AS negative_total_count

FROM dwh.fact_trips f
LEFT JOIN dwh.dim_location l
    ON f.pickup_location_key = l.location_key

GROUP BY
    l.borough,
    l.zone_name,
    l.service_zone;
