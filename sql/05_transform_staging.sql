-- ============================================================
-- File:    05_transform_staging.sql
-- Project: home_services_trends
-- Schema:  staging
-- Purpose: Transform and load raw wide-format data into the
--          clean long-format staging table.
--
-- Key transformations:
--   1. Exclude 463 null-date DMA rows
--   2. UNION ALL unpivot: 8 wide service columns → 1 trend_value
--   3. Cast date TEXT → DATE
--   4. Cast trend values TEXT → SMALLINT  (via NULLIF for empty strings)
--   5. Cast isPartial TEXT → BOOLEAN
--   6. Derive trend_year, trend_month, trend_quarter
--
-- Run as:  trends_user on database home_services_trends
-- Depends: 04_create_staging_table.sql must have been run first
-- Expect:  INSERT 0 94058
-- ============================================================


-- ── Safety: clear any previous load before inserting ────────
TRUNCATE staging.google_trends_clean;


-- ── Main INSERT — UNION ALL unpivot (8 blocks) ──────────────
INSERT INTO staging.google_trends_clean (
    trend_date,
    service,
    geo_code,
    trend_value,
    is_partial,
    trend_year,
    trend_month,
    trend_quarter
)

-- ── Block 1: Junk removal ────────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Junk removal"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Junk removal'

UNION ALL

-- ── Block 2: Tree service ────────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Tree service"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Tree service'

UNION ALL

-- ── Block 3: Pressure washing ────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Pressure washing"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Pressure washing'

UNION ALL

-- ── Block 4: Gutter cleaning ─────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Gutter cleaning"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Gutter cleaning'

UNION ALL

-- ── Block 5: Window cleaning ─────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Window cleaning"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Window cleaning'

UNION ALL

-- ── Block 6: Asphalt/concrete work ───────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Asphalt/concrete work"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Asphalt/concrete work'

UNION ALL

-- ── Block 7: Driveway sealing ────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Driveway sealing"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Driveway sealing'

UNION ALL

-- ── Block 8: Soft washing ────────────────────────────────────
SELECT
    raw.date::DATE,
    TRIM(raw.service),
    TRIM(raw.geo),
    CAST(NULLIF(TRIM(raw."Soft washing"), '') AS SMALLINT),
    COALESCE(raw."isPartial"::BOOLEAN, FALSE),
    EXTRACT(YEAR    FROM raw.date::DATE)::SMALLINT,
    EXTRACT(MONTH   FROM raw.date::DATE)::SMALLINT,
    EXTRACT(QUARTER FROM raw.date::DATE)::SMALLINT
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL
  AND raw.date <> ''
  AND raw.service = 'Soft washing';

-- Expected output: INSERT 0 94058


-- ── Validation queries ───────────────────────────────────────

-- A: Total row count (must = 94058)
SELECT COUNT(*) AS staging_rows
FROM   staging.google_trends_clean;

-- B: Row count by service
SELECT service, COUNT(*) AS row_count
FROM   staging.google_trends_clean
GROUP  BY service
ORDER  BY service;
-- Expected:
--   Asphalt/concrete work  →  7074
--   Driveway sealing       → 10218
--   Gutter cleaning        → 12314
--   Junk removal           → 13100
--   Pressure washing       → 13100
--   Soft washing           → 11528
--   Tree service           → 13362
--   Window cleaning        → 13362

-- C: Date range check
SELECT MIN(trend_date) AS earliest, MAX(trend_date) AS latest
FROM   staging.google_trends_clean;
-- Expected: 2020-12-27 to 2025-12-28

-- D: Trend value range (all must be 0-100, no NULLs)
SELECT
    service,
    MIN(trend_value)  AS min_val,
    MAX(trend_value)  AS max_val,
    COUNT(*) FILTER (WHERE trend_value IS NULL) AS nulls
FROM   staging.google_trends_clean
GROUP  BY service
ORDER  BY service;

-- E: Year distribution
SELECT trend_year, COUNT(*) AS row_count
FROM   staging.google_trends_clean
GROUP  BY trend_year
ORDER  BY trend_year;
-- Expected: 2020→359 | 2021→18668 | 2022→18668 | 2023→19027 | 2024→18668 | 2025→18668
