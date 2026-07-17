-- ============================================================
-- File:    02_create_raw_table.sql
-- Project: home_services_trends
-- Schema:  raw
-- Purpose: Create the raw import table that mirrors the
--          source CSV structure exactly. All 13 columns
--          stored as TEXT — no transformations at this layer.
--
-- Run as:  trends_user on database home_services_trends
-- Day:     Day 3
-- Depends: 01_create_schemas.sql must have been run first
-- Next:    03_load_raw_data.sql
-- ============================================================

DROP TABLE IF EXISTS raw.google_trends_services;

CREATE TABLE raw.google_trends_services (
    date                    TEXT,   -- Weekly dates e.g. '2020-12-27'. 463 rows are NULL (DMA batch).
    "Junk removal"          TEXT,   -- Trend score 0-100. NULL when row is for another service.
    "isPartial"             TEXT,   -- 'False' string. 463 rows are partial (excluded in staging).
    service                 TEXT,   -- One of 8 home-service category names. Never null.
    geo                     TEXT,   -- State code: US, US-AL ... US-WY. Never null.
    "Tree service"          TEXT,   -- Trend score. NULL unless row service = 'Tree service'.
    "Pressure washing"      TEXT,   -- Same pattern.
    "Gutter cleaning"       TEXT,   -- Same pattern.
    "Window cleaning"       TEXT,   -- Same pattern.
    "geoName"               TEXT,   -- DMA/metro label. Only populated in the 463 null-date rows.
    "Asphalt/concrete work" TEXT,   -- Same pattern.
    "Driveway sealing"      TEXT,   -- Same pattern.
    "Soft washing"          TEXT    -- Same pattern.
);

-- Verify table structure:
SELECT column_name, data_type, ordinal_position
FROM   information_schema.columns
WHERE  table_schema = 'raw'
  AND  table_name   = 'google_trends_services'
ORDER  BY ordinal_position;

-- Expected: 13 rows, all data_type = 'text'
