-- ============================================================
-- File:    06_create_dim_tables.sql
-- Project: home_services_trends
-- Schema:  analytics
-- Purpose: Create and populate the two dimension tables for
--          the star schema analytics layer.
--
--   analytics.dim_service  —  8 rows  (one per home-service category)
--   analytics.dim_geo      — 51 rows  (US national + 50 state codes)
--
-- Run as:  trends_user on database home_services_trends
-- Depends: 05_transform_staging.sql must have been run first
--          (staging.google_trends_clean must contain 94,058 rows)
-- Next:    07_create_fact_table.sql
--
-- Cross-checks at the end confirm every service name and geo
-- code in staging has a matching dim row.
-- Both cross-checks must return 0 rows before proceeding.
-- ============================================================


-- ════════════════════════════════════════════════════════════
-- PART 1: analytics.dim_service
-- 8 rows — one per confirmed service name in the dataset
-- ════════════════════════════════════════════════════════════

DROP TABLE IF EXISTS analytics.dim_service CASCADE;

CREATE TABLE analytics.dim_service (
    service_id       SERIAL       PRIMARY KEY,
    service_name     VARCHAR(60)  NOT NULL UNIQUE,
    service_category VARCHAR(40)  NOT NULL   -- logical grouping for Power BI slicers
);


-- ── Populate ─────────────────────────────────────────────────
-- Service names match exactly as they appear in staging.service.
-- Categories are hand-assigned for dashboard grouping/filtering.
INSERT INTO analytics.dim_service (service_name, service_category)
VALUES
    ('Asphalt/concrete work', 'Hardscaping'),
    ('Driveway sealing',      'Hardscaping'),
    ('Gutter cleaning',       'Maintenance'),
    ('Junk removal',          'Cleanup'),
    ('Pressure washing',      'Cleaning'),
    ('Soft washing',          'Cleaning'),
    ('Tree service',          'Landscaping'),
    ('Window cleaning',       'Cleaning');

-- Expected: INSERT 0 8


-- ── Verify dim_service ───────────────────────────────────────
SELECT service_id, service_name, service_category
FROM   analytics.dim_service
ORDER  BY service_id;

-- Expected:
--  service_id | service_name           | service_category
--  -----------+------------------------+-----------------
--      1      | Asphalt/concrete work  | Hardscaping
--      2      | Driveway sealing       | Hardscaping
--      3      | Gutter cleaning        | Maintenance
--      4      | Junk removal           | Cleanup
--      5      | Pressure washing       | Cleaning
--      6      | Soft washing           | Cleaning
--      7      | Tree service           | Landscaping
--      8      | Window cleaning        | Cleaning

SELECT COUNT(*) AS dim_service_rows FROM analytics.dim_service;
-- Expected: 8


-- ════════════════════════════════════════════════════════════
-- PART 2: analytics.dim_geo
-- 51 rows — US national aggregate + all 50 US state codes
-- Geo codes confirmed from Day 1 inspection of the source CSV
-- ════════════════════════════════════════════════════════════

DROP TABLE IF EXISTS analytics.dim_geo CASCADE;

CREATE TABLE analytics.dim_geo (
    geo_id      SERIAL       PRIMARY KEY,
    geo_code    VARCHAR(6)   NOT NULL UNIQUE,   -- US / US-AL / US-AZ etc.
    geo_type    VARCHAR(10)  NOT NULL,          -- 'national' or 'state'
    state_name  VARCHAR(50)                     -- NULL for the national 'US' row
);


-- ── Populate: national row first, then 50 states (alpha order) ─
INSERT INTO analytics.dim_geo (geo_code, geo_type, state_name)
VALUES
    -- National aggregate
    ('US',    'national', NULL),
    -- 50 US states
    ('US-AK', 'state', 'Alaska'),
    ('US-AL', 'state', 'Alabama'),
    ('US-AR', 'state', 'Arkansas'),
    ('US-AZ', 'state', 'Arizona'),
    ('US-CA', 'state', 'California'),
    ('US-CO', 'state', 'Colorado'),
    ('US-CT', 'state', 'Connecticut'),
    ('US-DE', 'state', 'Delaware'),
    ('US-FL', 'state', 'Florida'),
    ('US-GA', 'state', 'Georgia'),
    ('US-HI', 'state', 'Hawaii'),
    ('US-IA', 'state', 'Iowa'),
    ('US-ID', 'state', 'Idaho'),
    ('US-IL', 'state', 'Illinois'),
    ('US-IN', 'state', 'Indiana'),
    ('US-KS', 'state', 'Kansas'),
    ('US-KY', 'state', 'Kentucky'),
    ('US-LA', 'state', 'Louisiana'),
    ('US-MA', 'state', 'Massachusetts'),
    ('US-MD', 'state', 'Maryland'),
    ('US-ME', 'state', 'Maine'),
    ('US-MI', 'state', 'Michigan'),
    ('US-MN', 'state', 'Minnesota'),
    ('US-MO', 'state', 'Missouri'),
    ('US-MS', 'state', 'Mississippi'),
    ('US-MT', 'state', 'Montana'),
    ('US-NC', 'state', 'North Carolina'),
    ('US-ND', 'state', 'North Dakota'),
    ('US-NE', 'state', 'Nebraska'),
    ('US-NH', 'state', 'New Hampshire'),
    ('US-NJ', 'state', 'New Jersey'),
    ('US-NM', 'state', 'New Mexico'),
    ('US-NV', 'state', 'Nevada'),
    ('US-NY', 'state', 'New York'),
    ('US-OH', 'state', 'Ohio'),
    ('US-OK', 'state', 'Oklahoma'),
    ('US-OR', 'state', 'Oregon'),
    ('US-PA', 'state', 'Pennsylvania'),
    ('US-RI', 'state', 'Rhode Island'),
    ('US-SC', 'state', 'South Carolina'),
    ('US-SD', 'state', 'South Dakota'),
    ('US-TN', 'state', 'Tennessee'),
    ('US-TX', 'state', 'Texas'),
    ('US-UT', 'state', 'Utah'),
    ('US-VA', 'state', 'Virginia'),
    ('US-VT', 'state', 'Vermont'),
    ('US-WA', 'state', 'Washington'),
    ('US-WI', 'state', 'Wisconsin'),
    ('US-WV', 'state', 'West Virginia'),
    ('US-WY', 'state', 'Wyoming');

-- Expected: INSERT 0 51


-- ── Verify dim_geo ───────────────────────────────────────────
SELECT COUNT(*) AS total_geos FROM analytics.dim_geo;
-- Expected: 51

SELECT COUNT(*) FILTER (WHERE geo_type = 'state') AS state_count FROM analytics.dim_geo;
-- Expected: 50

SELECT COUNT(*) FILTER (WHERE geo_type = 'national') AS national_count FROM analytics.dim_geo;
-- Expected: 1

SELECT COUNT(*) FILTER (WHERE state_name IS NULL) AS null_names FROM analytics.dim_geo;
-- Expected: 1  (only the US national row has NULL state_name)

SELECT geo_id, geo_code, geo_type, state_name
FROM   analytics.dim_geo
ORDER  BY geo_type DESC, geo_code
LIMIT  6;
-- Should show: US (national) first, then US-AK, US-AL, US-AR, US-AZ, US-CA


-- ════════════════════════════════════════════════════════════
-- PART 3: Cross-checks against staging
-- BOTH queries must return 0 rows before running script 07.
-- Any rows returned = mismatch that will cause FK failures
-- in the fact table INSERT.
-- ════════════════════════════════════════════════════════════

-- Cross-check A: every staging service must exist in dim_service
SELECT DISTINCT s.service AS unmatched_service
FROM   staging.google_trends_clean s
LEFT   JOIN analytics.dim_service  d ON s.service = d.service_name
WHERE  d.service_id IS NULL;
-- Expected: 0 rows
-- If rows appear: service name casing mismatch. Check dim_service INSERT values.

-- Cross-check B: every staging geo_code must exist in dim_geo
SELECT DISTINCT s.geo_code AS unmatched_geo
FROM   staging.google_trends_clean s
LEFT   JOIN analytics.dim_geo      g ON s.geo_code = g.geo_code
WHERE  g.geo_id IS NULL;
-- Expected: 0 rows
-- If rows appear: geo code missing from dim_geo. Add the missing code before proceeding.
