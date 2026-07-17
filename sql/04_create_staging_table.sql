-- ============================================================
-- File:    04_create_staging_table.sql
-- Project: home_services_trends
-- Schema:  staging
-- Purpose: Create the clean long-format staging table
--          that receives transformed data from raw layer.
--
-- Run as:  trends_user on database home_services_trends
-- Depends: 01_create_schemas.sql must have been run first
-- Next:    05_transform_staging.sql  (load data into this table)
-- ============================================================


-- ── Drop and recreate ────────────────────────────────────────
DROP TABLE IF EXISTS staging.google_trends_clean;

CREATE TABLE staging.google_trends_clean (
    trend_date      DATE         NOT NULL,   -- Converted from raw TEXT date
    service         VARCHAR(60)  NOT NULL,   -- One of 8 home-service categories
    geo_code        VARCHAR(6)   NOT NULL,   -- US / US-AL / US-AZ etc.
    trend_value     SMALLINT,                -- Google Trends score 0-100 (NULL if missing)
    is_partial      BOOLEAN      NOT NULL DEFAULT FALSE,  -- TRUE = incomplete period
    trend_year      SMALLINT     NOT NULL,   -- Derived: EXTRACT(YEAR  FROM trend_date)
    trend_month     SMALLINT     NOT NULL,   -- Derived: EXTRACT(MONTH FROM trend_date)
    trend_quarter   SMALLINT     NOT NULL    -- Derived: EXTRACT(QUARTER FROM trend_date)
);


-- ── Indexes (created now, before data load for efficiency) ───
CREATE INDEX idx_stg_date    ON staging.google_trends_clean (trend_date);
CREATE INDEX idx_stg_service ON staging.google_trends_clean (service);
CREATE INDEX idx_stg_geo     ON staging.google_trends_clean (geo_code);


-- ── Verify structure ─────────────────────────────────────────
SELECT
    column_name,
    data_type,
    character_maximum_length,
    is_nullable,
    column_default
FROM information_schema.columns
WHERE table_schema = 'staging'
  AND table_name   = 'google_trends_clean'
ORDER BY ordinal_position;

-- Expected: 8 rows, types: DATE / VARCHAR / VARCHAR / SMALLINT / BOOLEAN / SMALLINT x3
