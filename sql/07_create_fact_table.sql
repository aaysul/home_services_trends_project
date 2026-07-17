-- ============================================================
-- File:    07_create_fact_table.sql
-- Project: home_services_trends
-- Schema:  analytics
-- Purpose: Create and populate the core fact table.
--          Joins staging data to dim_service and dim_geo
--          to produce a fully keyed star-schema fact table.
--
--   analytics.fact_trend_values
--     → FK to analytics.dim_service  (service_id)
--     → FK to analytics.dim_geo      (geo_id)
--
-- Run as:  trends_user on database home_services_trends
-- Depends: 06_create_dim_tables.sql must have been run first.
--          Both cross-checks in script 06 must return 0 rows.
-- Next:    08_create_views.sql
-- Expect:  INSERT 0 94058
-- ============================================================


-- ════════════════════════════════════════════════════════════
-- PART 1: Pre-flight check
-- Confirm both dim tables are populated before creating fact.
-- ════════════════════════════════════════════════════════════

SELECT COUNT(*) AS dim_service_rows FROM analytics.dim_service;
-- Must = 8. If 0, run 06_create_dim_tables.sql first.

SELECT COUNT(*) AS dim_geo_rows FROM analytics.dim_geo;
-- Must = 51. If 0, run 06_create_dim_tables.sql first.


-- ════════════════════════════════════════════════════════════
-- PART 2: Create the fact table
-- ════════════════════════════════════════════════════════════

DROP TABLE IF EXISTS analytics.fact_trend_values CASCADE;

CREATE TABLE analytics.fact_trend_values (
    fact_id        BIGSERIAL   PRIMARY KEY,

    -- Foreign keys to dimension tables
    service_id     INTEGER     NOT NULL
                       REFERENCES analytics.dim_service (service_id),
    geo_id         INTEGER     NOT NULL
                       REFERENCES analytics.dim_geo (geo_id),

    -- Date dimension stored directly for query performance
    trend_date     DATE        NOT NULL,
    trend_year     SMALLINT    NOT NULL,
    trend_month    SMALLINT    NOT NULL,
    trend_quarter  SMALLINT    NOT NULL,

    -- Measure
    trend_value    SMALLINT,                   -- Google Trends score 0-100
    is_partial     BOOLEAN     NOT NULL DEFAULT FALSE
);


-- ════════════════════════════════════════════════════════════
-- PART 3: Load fact table from staging via dimension JOINs
-- ════════════════════════════════════════════════════════════

INSERT INTO analytics.fact_trend_values (
    service_id,
    geo_id,
    trend_date,
    trend_year,
    trend_month,
    trend_quarter,
    trend_value,
    is_partial
)
SELECT
    d.service_id,
    g.geo_id,
    s.trend_date,
    s.trend_year,
    s.trend_month,
    s.trend_quarter,
    s.trend_value,
    s.is_partial
FROM staging.google_trends_clean   s
JOIN analytics.dim_service         d  ON s.service  = d.service_name
JOIN analytics.dim_geo             g  ON s.geo_code = g.geo_code
WHERE s.is_partial = FALSE;

-- Expected output: INSERT 0 94058


-- ════════════════════════════════════════════════════════════
-- PART 4: Add indexes for query performance
-- Created AFTER the bulk INSERT for faster loading.
-- These support Power BI DirectQuery and filtered ad-hoc queries.
-- ════════════════════════════════════════════════════════════

CREATE INDEX idx_fact_date        ON analytics.fact_trend_values (trend_date);
CREATE INDEX idx_fact_service_id  ON analytics.fact_trend_values (service_id);
CREATE INDEX idx_fact_geo_id      ON analytics.fact_trend_values (geo_id);
CREATE INDEX idx_fact_year_month  ON analytics.fact_trend_values (trend_year, trend_month);

-- Verify indexes created:
SELECT indexname, indexdef
FROM   pg_indexes
WHERE  schemaname = 'analytics'
  AND  tablename  = 'fact_trend_values'
ORDER  BY indexname;

-- Expected: 5 rows (1 primary key + 4 named indexes above)


-- ════════════════════════════════════════════════════════════
-- PART 5: Refresh planner statistics
-- Run ANALYZE immediately after bulk INSERT so the query
-- planner has accurate row-count and value distribution data.
-- ════════════════════════════════════════════════════════════

ANALYZE analytics.fact_trend_values;
ANALYZE analytics.dim_service;
ANALYZE analytics.dim_geo;


-- ════════════════════════════════════════════════════════════
-- PART 6: Validation queries
-- ════════════════════════════════════════════════════════════

-- A: Total row count (must = 94058)
SELECT COUNT(*) AS fact_rows
FROM   analytics.fact_trend_values;

-- B: Row count by service (join dim to show names)
SELECT
    d.service_name,
    COUNT(*) AS row_count
FROM   analytics.fact_trend_values f
JOIN   analytics.dim_service       d ON f.service_id = d.service_id
GROUP  BY d.service_name
ORDER  BY d.service_name;

-- Expected:
--  service_name           |  row_count
--  -----------------------+-----------
--  Asphalt/concrete work  |    7,074
--  Driveway sealing       |   10,218
--  Gutter cleaning        |   12,314
--  Junk removal           |   13,100
--  Pressure washing       |   13,100
--  Soft washing           |   11,528
--  Tree service           |   13,362
--  Window cleaning        |   13,362

-- C: No orphaned service_id (FK integrity check)
SELECT COUNT(*) AS orphaned_services
FROM   analytics.fact_trend_values f
LEFT   JOIN analytics.dim_service  d ON f.service_id = d.service_id
WHERE  d.service_id IS NULL;
-- Expected: 0

-- D: No orphaned geo_id (FK integrity check)
SELECT COUNT(*) AS orphaned_geos
FROM   analytics.fact_trend_values f
LEFT   JOIN analytics.dim_geo      g ON f.geo_id = g.geo_id
WHERE  g.geo_id IS NULL;
-- Expected: 0

-- E: Date range check
SELECT MIN(trend_date) AS earliest, MAX(trend_date) AS latest
FROM   analytics.fact_trend_values;
-- Expected: 2020-12-27 to 2025-12-28

-- F: Trend value range and null check
SELECT
    MIN(trend_value)                                AS global_min,
    MAX(trend_value)                                AS global_max,
    COUNT(*) FILTER (WHERE trend_value IS NULL)     AS null_count,
    COUNT(*) FILTER (WHERE trend_value = 0)         AS zero_count
FROM analytics.fact_trend_values;
-- Expected: min=0 | max=100 | null_count=0 | zero_count=53821
-- Note: 53,821 zero values are legitimate Google Trends scores
-- (interest too low to register). They are NOT errors.

-- G: End-to-end star schema join — proof the FK chain works
SELECT
    f.trend_date,
    d.service_name,
    g.geo_code,
    g.state_name,
    f.trend_value
FROM   analytics.fact_trend_values f
JOIN   analytics.dim_service       d ON f.service_id = d.service_id
JOIN   analytics.dim_geo           g ON f.geo_id     = g.geo_id
WHERE  d.service_name = 'Tree service'
  AND  g.geo_code     = 'US-CA'
ORDER  BY f.trend_date
LIMIT  5;
-- Expected: 5 weekly rows for Tree service in California
-- trend_value should be in the range 40-100 for US-CA (avg confirmed at 67.3)

-- H: Average by service — must match vw_service_ranking expected values
SELECT
    d.service_name,
    ROUND(AVG(f.trend_value)::NUMERIC, 1) AS avg_trend
FROM   analytics.fact_trend_values f
JOIN   analytics.dim_service       d ON f.service_id = d.service_id
GROUP  BY d.service_name
ORDER  BY avg_trend DESC;

-- Expected:
--  service_name           |  avg_trend
--  -----------------------+-----------
--  Tree service           |    40.6
--  Junk removal           |    27.6
--  Window cleaning        |    23.5
--  Pressure washing       |    23.3
--  Gutter cleaning        |    17.7
--  Driveway sealing       |     4.6
--  Soft washing           |     3.1
--  Asphalt/concrete work  |     0.6
