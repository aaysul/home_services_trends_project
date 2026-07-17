-- File: sql/05_transform_staging.sql (Part 2 of 3)
-- Uses UNION ALL for inserting records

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
-- ── Block 1: Junk removal ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Junk removal"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL
AND		raw.date <> ''
AND		raw.service = 'Junk removal'
UNION ALL
-- ── Block 2: Tree service ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Tree service"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Tree service'
UNION ALL
-- ── Block 3: Pressure washing ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Pressure washing"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Pressure washing'
UNION ALL
-- ── Block 4: Gutter cleaning ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Gutter cleaning"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Gutter cleaning'
UNION ALL
-- ── Block 5: Window cleaning ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Window cleaning"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Window cleaning'
UNION ALL
-- ── Block 6: Asphalt/concrete work ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Asphalt/concrete work"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Asphalt/concrete work'
UNION ALL
-- ── Block 7: Driveway sealing ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Driveway sealing"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Driveway sealing'
UNION ALL
-- ── Block 8: Soft washing ─────────────────────────────────────────
SELECT 
	TRIM(raw.date)::DATE,
	TRIM(raw.service),
	TRIM(raw.geo),
	CAST(NULLIF(TRIM(raw."Soft washing"),'') AS NUMERIC)::SMALLINT,
	COALESCE(raw."isPartial"::BOOLEAN, FALSE),
	EXTRACT (YEAR		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (MONTH		FROM raw.date::DATE)::SMALLINT,
	EXTRACT (QUARTER	FROM raw.date::DATE)::SMALLINT
FROM 	raw.google_trends_services raw
WHERE	raw.date IS NOT NULL AND raw.date <> ''
AND		raw.service = 'Soft washing';

-- Expected output: INSERT 0 94058

-- Following statement uses optimized single scan instead of UNION ALL

INSERT INTO staging.google_trends_clean (
    trend_date, service, geo_code, trend_value, 
    is_partial, trend_year, trend_month, trend_quarter 
)
SELECT 
    TRIM(raw.date)::DATE AS trend_date,
    TRIM(raw.service) AS service,
    TRIM(raw.geo) AS geo_code,
    -- Dynamically extract the correct numeric value based on the service name
    CAST(
        NULLIF(
            TRIM(
                CASE TRIM(raw.service)
                    WHEN 'Junk removal'           THEN raw."Junk removal"
                    WHEN 'Tree service'           THEN raw."Tree service"
                    WHEN 'Pressure washing'       THEN raw."Pressure washing"
                    WHEN 'Gutter cleaning'         THEN raw."Gutter cleaning"
                    WHEN 'Window cleaning'         THEN raw."Window cleaning"
                    WHEN 'Asphalt/concrete work'   THEN raw."Asphalt/concrete work"
                    WHEN 'Driveway sealing'        THEN raw."Driveway sealing"
                    WHEN 'Soft washing'            THEN raw."Soft washing"
                END
            ),
            ''
        ) AS NUMERIC
    )::SMALLINT AS trend_value,
    COALESCE(raw."isPartial"::BOOLEAN, FALSE) AS is_partial,
    EXTRACT(YEAR    FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_year,
    EXTRACT(MONTH   FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_month,
    EXTRACT(QUARTER FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_quarter
FROM raw.google_trends_services raw
WHERE raw.date IS NOT NULL 
  AND raw.date <> ''
  -- Filters all 8 target services at the exact same time
  AND TRIM(raw.service) IN (
      'Junk removal', 'Tree service', 'Pressure washing', 'Gutter cleaning',
      'Window cleaning', 'Asphalt/concrete work', 'Driveway sealing', 'Soft washing'
  );

-- Expected output: INSERT 0 94058

-- Following uses the advanced CROSS JOIN LATERAL for inserting records
INSERT INTO staging.google_trends_clean (
    trend_date, service, geo_code, trend_value, 
    is_partial, trend_year, trend_month, trend_quarter 
)
SELECT 
    TRIM(raw.date)::DATE AS trend_date,
    v.service_name AS service,
    TRIM(raw.geo) AS geo_code,
    CAST(NULLIF(TRIM(v.raw_value), '') AS NUMERIC)::SMALLINT AS trend_value,
    COALESCE(raw."isPartial"::BOOLEAN, FALSE) AS is_partial,
    EXTRACT(YEAR    FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_year,
    EXTRACT(MONTH   FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_month,
    EXTRACT(QUARTER FROM TRIM(raw.date)::DATE)::SMALLINT AS trend_quarter
FROM raw.google_trends_services raw
-- The LATERAL subquery acts like a dynamic row generator per record
CROSS JOIN LATERAL (
    VALUES 
        ('Junk removal',           raw."Junk removal"),
        ('Tree service',           raw."Tree service"),
        ('Pressure washing',       raw."Pressure washing"),
        ('Gutter cleaning',         raw."Gutter cleaning"),
        ('Window cleaning',         raw."Window cleaning"),
        ('Asphalt/concrete work',   raw."Asphalt/concrete work"),
        ('Driveway sealing',        raw."Driveway sealing"),
        ('Soft washing',            raw."Soft washing")
) AS v(service_name, raw_value)
WHERE raw.date IS NOT NULL 
  AND raw.date <> ''
  -- Ensure we only insert rows where the unpivoted service matches the actual row context
  AND TRIM(raw.service) = v.service_name;

-- Validation Queries
-- File: sql/04_transform_staging.sql (Part 3 of 3)

-- Check A: Total row count

SELECT COUNT(*) AS staging_rows
FROM	staging.google_trends_clean;

-- Expected: 94058
-- (94521 raw rows minus 463 excluded null-date DMA rows)

-- Check B: Row count by service

SELECT service, COUNT(*) AS row_count
FROM   staging.google_trends_clean
GROUP  BY service
ORDER  BY service;

-- Expected counts (confirmed from Day 1 data profile)
--  service					|  row_count
-- -------------------------+-----------
--  Asphalt/concrete work	|	 7074
--  Driveway sealing		|	10218
--  Gutter cleaning			|	12314
--  Junk removal			|	13100
--  Pressure washing		|	13100
--  Soft washing			|	11528
--  Tree service			|	13362
--  Window cleaning 		|	13362
--	TOTAL					|	94058


-- Check C: Date range and type

SELECT
	MIN(trend_date) AS earliest_date,
	MAX(trend_date) AS latest_date,
	COUNT (DISTINCT trend_date) AS unique_weeks
FROM staging.google_trends_clean;

-- Expected: 
-- earliest_date  |  latest_date  |  unique_weeks
-- ---------------+---------------+--------------
-- 2020-12-27	  |  2025-12-28   |  262

-- Check D: Trend value range sanity
SELECT 
	service,
	MIN(trend_value) AS min_val,
	MAX(trend_value) AS max_val,
	AVG(trend_value)::NUMERIC(5,1) AS avg_val,
	COUNT(*) FILTER (WHERE trend_value IS NULL) AS null_values
FROM staging.google_trends_clean
GROUP BY service
ORDER BY service;

-- All min/max values must be between 0 and 100
-- null_values should be 0 for all services
-- (every row matched its own service column in raw)

-- Check E: Year distribution
SELECT trend_year, COUNT(*) AS row_count
FROM   staging.google_trends_clean
GROUP  BY trend_year
ORDER  BY trend_year;

-- Expected matches (matches Day 1 date profile):
--  trend_year		|  row_count
-- -----------------+------------
--  2020			|	 359
--  2021			|  18668
--  2022			|  18668
--  2023			|  19027
--  2024			|  18668
--  2025			|  18668

-- Check F: Sample rows (visual inspection)
SELECT	* 
FROM	staging.google_trends_clean
ORDER	BY trend_date, service, geo_code
LIMIT	15;

-- What to confirm:
-- trend_date shows actual DATE values (not strings)
-- service is clean with correct capitalisation
-- geo_code shows US / US-AL format
-- trend_value is a whole number 0-100
-- is_partial is FALSE for all rows
-- trend_year / trend_month / trend_quarter look correct