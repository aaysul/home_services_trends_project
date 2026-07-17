-- ============================================================
-- File:    03_load_raw_data.sql
-- Project: home_services_trends
-- Schema:  raw
-- Purpose: Load the source CSV into raw.google_trends_services
--          using PostgreSQL \copy command.
--
-- IMPORTANT: Update the file path below before running.
--            Use forward slashes even on Windows.
--
-- Run as:  trends_user from psql command line
-- Day:     Day 3
-- Depends: 02_create_raw_table.sql must have been run first
-- Expect:  COPY 94521
-- Next:    04_create_staging_table.sql
-- ============================================================

-- ── Step 1: confirm table is empty before loading ────────────
SELECT COUNT(*) AS pre_load_count FROM raw.google_trends_services;
-- Expected: 0  (if not 0, run TRUNCATE raw.google_trends_services; first)


-- ── Step 2: load the CSV ─────────────────────────────────────
-- Run this from the psql prompt (not pgAdmin query tool).
-- \copy reads the file from your local machine.
-- Update the path to match your actual file location.

\copy raw.google_trends_services (
    date, "Junk removal", "isPartial", service, geo,
    "Tree service", "Pressure washing", "Gutter cleaning",
    "Window cleaning", "geoName", "Asphalt/concrete work",
    "Driveway sealing", "Soft washing"
)
FROM 'C:/path/to/home_services_trends_project/data/services_trends_all_states_2021_2026_with_retries.csv'
WITH (
    FORMAT    CSV,
    HEADER    TRUE,
    DELIMITER ',',
    ENCODING  'UTF8',
    NULL      ''
);

-- Expected output: COPY 94521


-- ── Step 3: validation queries ───────────────────────────────

-- A: Total row count (must = 94521)
SELECT COUNT(*) AS imported_rows FROM raw.google_trends_services;

-- B: 8 distinct service names
SELECT service, COUNT(*) AS row_count
FROM   raw.google_trends_services
GROUP  BY service
ORDER  BY service;

-- C: 463 null-date DMA rows
SELECT COUNT(*) AS null_date_rows
FROM   raw.google_trends_services
WHERE  date IS NULL OR date = '';
-- Expected: 463

-- D: 51 unique geo codes
SELECT COUNT(DISTINCT geo) AS unique_geos
FROM   raw.google_trends_services;
-- Expected: 51

-- E: Sample rows — confirm no column shifts
SELECT *
FROM   raw.google_trends_services
LIMIT  5;
