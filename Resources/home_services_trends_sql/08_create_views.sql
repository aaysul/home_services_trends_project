-- ============================================================
-- File:    08_create_views.sql
-- Project: home_services_trends
-- Schema:  analytics
-- Purpose: Create all 6 reporting views on top of
--          staging.google_trends_clean.
--
-- Views created:
--   1. analytics.vw_monthly_summary        (dashboard time-series)
--   2. analytics.vw_service_ranking        (national demand rank)
--   3. analytics.vw_state_service_ranking  (state rank per service)
--   4. analytics.vw_yoy_growth             (2021 vs 2024 growth)
--   5. analytics.vw_seasonality            (peak month per service)
--   6. analytics.vw_opportunity_score      (demand x stability score)
--
-- Run as:  trends_user on database home_services_trends
-- Depends: 05_transform_staging.sql must have been run first
--          (94,058 rows must exist in staging.google_trends_clean)
-- ============================================================


-- ════════════════════════════════════════════════════════════
-- VIEW 1: vw_monthly_summary
-- Purpose: Roll up weekly records to monthly avg/max/min
--          per service and geo. Primary dashboard feed for
--          time-series and seasonality charts in Power BI.
-- Rows:    ~8,000+ (varies by month/service/geo combinations)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_monthly_summary AS
SELECT
    s.trend_year,
    s.trend_month,
    s.trend_quarter,
    s.service,
    s.geo_code,
    COUNT(*)                              AS week_count,
    ROUND(AVG(s.trend_value)::NUMERIC, 1) AS avg_trend,
    MAX(s.trend_value)                    AS max_trend,
    MIN(s.trend_value)                    AS min_trend
FROM staging.google_trends_clean s
WHERE s.is_partial = FALSE
GROUP BY
    s.trend_year,
    s.trend_month,
    s.trend_quarter,
    s.service,
    s.geo_code
ORDER BY
    s.trend_year,
    s.trend_month,
    s.service,
    s.geo_code;

-- Quick check:
-- SELECT * FROM analytics.vw_monthly_summary
-- WHERE geo_code = 'US' AND service = 'Tree service'
-- ORDER BY trend_year, trend_month LIMIT 6;


-- ════════════════════════════════════════════════════════════
-- VIEW 2: vw_service_ranking
-- Purpose: Rank all 8 services by average demand nationally.
--          Uses DENSE_RANK so tied services share a rank
--          without gaps.
-- Rows:    8  (one per service)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_service_ranking AS
SELECT
    service,
    ROUND(AVG(trend_value)::NUMERIC, 1)                AS avg_trend,
    MAX(trend_value)                                   AS peak_trend,
    MIN(trend_value)                                   AS floor_trend,
    COUNT(*)                                           AS total_weeks,
    DENSE_RANK() OVER (ORDER BY AVG(trend_value) DESC) AS demand_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE
GROUP BY service
ORDER BY demand_rank;

-- Expected output:
--  demand_rank | service                | avg_trend
--  ------------+------------------------+----------
--       1      | Tree service           |   40.6
--       2      | Junk removal           |   27.6
--       3      | Window cleaning        |   23.5
--       4      | Pressure washing       |   23.3
--       5      | Gutter cleaning        |   17.7
--       6      | Driveway sealing       |    4.6
--       7      | Soft washing           |    3.1
--       8      | Asphalt/concrete work  |    0.6


-- ════════════════════════════════════════════════════════════
-- VIEW 3: vw_state_service_ranking
-- Purpose: Rank states within each service by average trend
--          score. PARTITION BY service gives each service its
--          own independent 1-to-50 ranking.
--          National 'US' row excluded from state rankings.
-- Rows:    352  (8 services x varying states; not all services cover all 50 states)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_state_service_ranking AS
SELECT
    service,
    geo_code,
    ROUND(AVG(trend_value)::NUMERIC, 1)   AS avg_trend,
    MAX(trend_value)                      AS peak_trend,
    COUNT(*)                              AS total_weeks,
    DENSE_RANK() OVER (
        PARTITION BY service
        ORDER BY AVG(trend_value) DESC
    )                                     AS state_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE
  AND geo_code  <> 'US'
GROUP BY service, geo_code
ORDER BY service, state_rank;

-- Sample check: top 5 states for Tree service
-- SELECT geo_code, avg_trend, state_rank
-- FROM   analytics.vw_state_service_ranking
-- WHERE  service = 'Tree service'
-- ORDER  BY state_rank LIMIT 5;
--
-- Expected:
--  geo_code | avg_trend | state_rank
--  US-CA    |   67.3    |     1
--  US-NC    |   60.0    |     2
--  US-TN    |   59.3    |     3
--  US-VA    |   55.9    |     4
--  US-WA    |   55.5    |     5


-- ════════════════════════════════════════════════════════════
-- VIEW 4: vw_yoy_growth
-- Purpose: Compare 2021 vs 2024 average demand per service
--          at state level. Returns absolute change, percentage
--          change, and a plain-English trend_direction label.
-- Rows:    8  (one per service)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_yoy_growth AS
WITH base AS (
    SELECT
        service,
        ROUND(AVG(trend_value) FILTER (WHERE trend_year = 2021)::NUMERIC, 1) AS avg_2021,
        ROUND(AVG(trend_value) FILTER (WHERE trend_year = 2024)::NUMERIC, 1) AS avg_2024
    FROM staging.google_trends_clean
    WHERE is_partial = FALSE
      AND geo_code  <> 'US'
      AND trend_year IN (2021, 2024)
    GROUP BY service
)
SELECT
    service,
    avg_2021,
    avg_2024,
    ROUND((avg_2024 - avg_2021)::NUMERIC, 1)                                AS abs_change,
    ROUND(((avg_2024 - avg_2021) / NULLIF(avg_2021, 0) * 100)::NUMERIC, 1)  AS pct_change,
    CASE
        WHEN avg_2024 > avg_2021 * 1.10  THEN 'Growing'
        WHEN avg_2024 < avg_2021 * 0.90  THEN 'Declining'
        ELSE 'Stable'
    END AS trend_direction
FROM base
ORDER BY pct_change DESC;

-- Expected output:
--  service                | avg_2021 | avg_2024 | pct_change | trend_direction
--  Soft washing           |   1.0    |   2.2    |   +120.0   | Growing
--  Pressure washing       |  19.7    |  20.5    |    +4.1    | Stable
--  Asphalt/concrete work  |   0.7    |   0.7    |     0.0    | Stable
--  Junk removal           |  25.3    |  24.0    |    -5.1    | Stable
--  Window cleaning        |  22.9    |  20.6    |   -10.0    | Declining
--  Tree service           |  46.0    |  35.4    |   -23.0    | Declining
--  Gutter cleaning        |  20.5    |  11.9    |   -42.0    | Declining
--  Driveway sealing       |   7.6    |   1.9    |   -75.0    | Declining


-- ════════════════════════════════════════════════════════════
-- VIEW 5: vw_seasonality
-- Purpose: Average trend score per service by calendar month
--          across all years and states. Reveals peak and
--          off-peak months for operational/marketing planning.
-- Rows:    96  (8 services x 12 months)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_seasonality AS
SELECT
    service,
    trend_month,
    TO_CHAR(TO_DATE(trend_month::TEXT, 'MM'), 'Month') AS month_name,
    ROUND(AVG(trend_value)::NUMERIC, 1)                AS avg_trend,
    MAX(trend_value)                                   AS peak_trend,
    DENSE_RANK() OVER (
        PARTITION BY service
        ORDER BY AVG(trend_value) DESC
    )                                                  AS peak_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE
  AND geo_code  <> 'US'
GROUP BY service, trend_month
ORDER BY service, trend_month;

-- Sample check: Junk removal monthly profile
-- SELECT trend_month, month_name, avg_trend, peak_rank
-- FROM   analytics.vw_seasonality
-- WHERE  service = 'Junk removal'
-- ORDER  BY trend_month;
--
-- Expected:
--  month | month_name | avg_trend | peak_rank
--    1   | January    |   18.0    |    12   (lowest)
--    6   | June       |   33.0    |     1   (peak)
--
-- Pressure washing peak: June (avg 34.4)
-- Gutter cleaning peak:  October-November (autumn leaf season)


-- ════════════════════════════════════════════════════════════
-- VIEW 6: vw_opportunity_score
-- Purpose: Combine average demand and demand stability into a
--          single opportunity index per service-state pair.
--          Formula: avg_trend * (1 - stddev/avg)
--          High demand + low volatility = highest score.
-- Rows:    352  (8 services x varying states; not all services cover all 50 states)
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW analytics.vw_opportunity_score AS
WITH base AS (
    SELECT
        service,
        geo_code,
        ROUND(AVG(trend_value)::NUMERIC, 1) 	AS avg_trend,
        ROUND(STDDEV(trend_value)::NUMERIC, 2)	AS stddev_trend,
        COUNT(*)                                AS week_count
    FROM staging.google_trends_clean
    WHERE is_partial = FALSE
      AND geo_code  <> 'US'
    GROUP BY service, geo_code
),
scored AS (
    SELECT
        service,
        geo_code,
        avg_trend,
        stddev_trend,
        week_count,
        -- Stability score: 1.0 = perfectly stable, 0 = stddev equals avg
        -- GREATEST(0,...) prevents negative scores on highly volatile markets
        ROUND(
            GREATEST(0, 1 - (stddev_trend / NULLIF(avg_trend, 0)))
        ::NUMERIC, 3)                           AS stability_score,
        -- Opportunity score: demand weighted by stability
        -- NULLIF prevents division-by-zero on near-zero baseline services
        ROUND(
            avg_trend * GREATEST(0, 1 - (stddev_trend / NULLIF(avg_trend, 0)))
        ::NUMERIC, 1)                           AS opportunity_score
    FROM base
)
SELECT
    service,
    geo_code,
    avg_trend,
    stddev_trend,
    stability_score,
    opportunity_score,
    week_count,
    DENSE_RANK() OVER (ORDER BY opportunity_score DESC)                        AS overall_rank,
    DENSE_RANK() OVER (PARTITION BY service ORDER BY opportunity_score DESC)   AS rank_within_service
FROM scored
ORDER BY opportunity_score DESC;

-- Top 5 check:
-- SELECT service, geo_code, avg_trend, opportunity_score, overall_rank
-- FROM   analytics.vw_opportunity_score LIMIT 5;
--
-- Expected:
--  service          | geo_code | avg_trend | overall_rank
--  Tree service     | US-CA    |   67.3    |      1
--  Pressure washing | US-FL    |   60.8    |      2
--  Tree service     | US-NC    |   60.0    |      3
--  Tree service     | US-TN    |   59.3    |      4
--  Junk removal     | US-GA    |   57.1    |      5


-- ════════════════════════════════════════════════════════════
-- VALIDATION — run after all 6 views are created
-- ════════════════════════════════════════════════════════════

-- Check 1: all 6 views exist in analytics schema
SELECT table_name
FROM   information_schema.views
WHERE  table_schema = 'analytics'
ORDER  BY table_name;
-- Expected: 6 rows

-- Check 2: row counts
SELECT COUNT(*) FROM analytics.vw_service_ranking;          -- Expected: 8
SELECT COUNT(*) FROM analytics.vw_state_service_ranking;    -- Expected: 352
SELECT COUNT(*) FROM analytics.vw_yoy_growth;               -- Expected: 8
SELECT COUNT(*) FROM analytics.vw_seasonality;              -- Expected: 96
SELECT COUNT(*), COUNT(*) FILTER (WHERE overall_rank IS NULL) AS null_ranks
FROM   analytics.vw_opportunity_score;                      -- Expected: 352, 0

-- Check 3: Tree service is ranked 1st nationally
SELECT service, avg_trend, demand_rank
FROM   analytics.vw_service_ranking WHERE demand_rank = 1;
-- Expected: Tree service | 40.6 | 1

-- Check 4: Soft washing is Growing
SELECT service, pct_change, trend_direction
FROM   analytics.vw_yoy_growth WHERE service = 'Soft washing';
-- Expected: Soft washing | 120.0 | Growing

-- Check 5: Junk removal peak month is June
SELECT service, trend_month, month_name, avg_trend
FROM   analytics.vw_seasonality
WHERE  service = 'Junk removal' AND peak_rank = 1;
-- Expected: Junk removal | 6 | June | 33.0


-- ════════════════════════════════════════════════════════════
-- HELPER QUERIES — save copies in exports/ folder
-- ════════════════════════════════════════════════════════════

-- Helper A: top services nationally
-- SELECT demand_rank, service, avg_trend, peak_trend
-- FROM   analytics.vw_service_ranking ORDER BY demand_rank;

-- Helper B: top 10 states overall (all services combined)
-- SELECT geo_code,
--        ROUND(AVG(avg_trend)::NUMERIC, 1)                AS overall_avg,
--        DENSE_RANK() OVER (ORDER BY AVG(avg_trend) DESC) AS overall_state_rank
-- FROM   analytics.vw_state_service_ranking
-- GROUP  BY geo_code ORDER BY overall_state_rank LIMIT 10;
-- Expected top: US-CA 39.6 | US-FL 39.3 | US-GA 34.8 | US-PA 34.5 | US-NC 32.9

-- Helper C: peak month per service
-- SELECT service, trend_month, month_name, avg_trend
-- FROM   analytics.vw_seasonality WHERE peak_rank = 1
-- ORDER  BY avg_trend DESC;

-- Helper D: growing vs declining services
-- SELECT service, avg_2021, avg_2024, pct_change, trend_direction
-- FROM   analytics.vw_yoy_growth ORDER BY pct_change DESC;
