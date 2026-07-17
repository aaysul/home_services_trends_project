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

-- fact_trend_values: 94,058 rows loaded via staging JOIN
CREATE TABLE analytics.fact_trend_values (
	fact_id			BIGSERIAL	PRIMARY KEY, 
	service_id		INTEGER		NOT NULL	REFERENCES analytics.dim_service(service_id), 
	geo_id			INTEGER 	NOT NULL 	REFERENCES analytics.dim_geo(geo_id), 
	trend_date		DATE		NOT NULL, 
	trend_year		SMALLINT	NOT NULL, 
	trend_month		SMALLINT	NOT NULL, 
	trend_quarter	SMALLINT	NOT NULL, 
	trend_value		SMALLINT, 
	is_partial		BOOLEAN		NOT NULL 	DEFAULT FALSE	
);


INSERT INTO analytics.fact_trend_values(
	service_id, 
	geo_id, 
	trend_date, 
	trend_year, 
	trend_month, 
	trend_quarter, 
	trend_value, 
	is_partial	
)
SELECT  d.service_id, 
		g.geo_id, 
		s.trend_date, 
		s.trend_year, 
		s.trend_month, 
		s.trend_quarter, 
		s.trend_value, 
		s.is_partial
FROM	staging.google_trends_clean s
JOIN	analytics.dim_service		d ON s.service = d.service_name
JOIN	analytics.dim_geo			g ON s.geo_code = g.geo_code
WHERE	s.is_partial = FALSE;
-- Expected: INSERT 0 94058

-- 4 indexes added after load
CREATE INDEX idx_fact_date 			ON analytics.fact_trend_values (trend_date);
CREATE INDEX idx_fact_service_id	ON analytics.fact_trend_values (service_id);
CREATE INDEX idx_fact_geo_id		ON analytics.fact_trend_values (geo_id);
CREATE INDEX idx_fact_year_month	ON analytics.fact_trend_values (trend_year, trend_month);

-- Raw-to-Staging Consistency Validation

-- Raw total
SELECT COUNT(*) AS raw_rows FROM raw.google_trends_services;
-- Expected: 94521

-- Excluded null-date rows
SELECT COUNT(*) AS excluded_rows FROM raw.google_trends_services
WHERE date IS NULL OR date = '';
-- Expected: 463

-- Staging total (must = raw - excluded)
SELECT COUNT(*) AS staging_rows FROM staging.google_trends_clean;
-- Expected: 94058 (94521 - 463 = 94058)

-- Reconciliation in one query:
SELECT
	(SELECT COUNT(*) FROM raw.google_trends_services) AS raw_total, 
	(SELECT COUNT(*) FROM raw.google_trends_services WHERE date IS NULL OR date = '') AS excluded, 
	(SELECT COUNT(*) FROM staging.google_trends_clean) AS staging_total, 
	(SELECT COUNT(*) FROM raw.google_trends_services) - 
	(SELECT COUNT(*) FROM raw.google_trends_services WHERE date IS NULL OR date = '') - 
	(SELECT COUNT(*) FROM staging.google_trends_clean) AS discrepancy;
-- Discrepancy must be 0


-- Verify indexes
SELECT 	indexname, indexdef
FROM 	pg_indexes
WHERE 	schemaname = 'analytics'
AND		tablename = 'fact_trend_values'
ORDER 	BY indexname;
-- Expected: 5 rows (1 primary key + 4 named indexes above)

-- Run ANALYZE so query planner know exact number of rows and value distribution data
ANALYZE analytics.fact_trend_values;
ANALYZE analytics.dim_service;
ANALYZE analytics.dim_geo;

-- Validation queries

-- A: Total row count
SELECT COUNT(*) AS fact_rows
FROM analytics.fact_trend_values;
-- Expected: 94058

-- B: Row count by service
SELECT 	d.service_name, COUNT(*) as row_count
FROM 	analytics.fact_trend_values f
JOIN 	analytics.dim_service d ON f.service_id = d.service_id
GROUP 	BY d.service_name
ORDER 	BY d.service_name;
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
SELECT 	COUNT(*) AS orphaned_services
FROM 	analytics.fact_trend_values f
LEFT	JOIN analytics.dim_service 	d ON f.service_id = d.service_id
WHERE	d.service_id IS NULL;
-- Expected: 0

-- D: No orphaned geo_id (FK integrity check)
SELECT 	COUNT(*) AS orphaned_geos
FROM 	analytics.fact_trend_values f
LEFT	JOIN analytics.dim_geo 		g ON f.geo_id = g.geo_id
WHERE	g.geo_id IS NULL;
-- Expected: 0

-- E: Date range check
SELECT 	MIN(trend_date) AS earliest_date,
		MAX(trend_date) AS latest_date
FROM	analytics.fact_trend_values;
-- Expected: 2020-12-27 to 2025-12-28

-- F: Trend value range and null check
SELECT	MIN(trend_value)	AS global_min,
		MAX(trend_value)	AS global_max,
		COUNT(*) FILTER (WHERE trend_value IS NULL) AS null_count,
		COUNT(*) FILTER (WHERE trend_value = 0) AS zero_count
FROM	analytics.fact_trend_values;
-- Expected: min=0 | max=100 | null_count=0 | zero_count=53821
-- Note: 53,821 zero values are legitimate Google Trends scores
-- (interest too low to register). They are NOT errors.

-- G: End-to-End star schema join - proof that FK chain works
SELECT 	f.trend_date,
		d.service_name,
		g.geo_code,
		g.state_name,
		f.trend_value
FROM 	analytics.fact_trend_values f
JOIN	analytics.dim_service		d ON f.service_id = d.service_id
JOIN	analytics.dim_geo			g ON f.geo_id = g.geo_id
WHERE	d.service_name = 'Tree service'
AND		g.geo_code = 'US-CA'
ORDER	BY f.trend_date
LIMIT	5;
-- Expected: 5 weekly rows for Tree service in California
-- trend_value should be in the range 40-100 for US-CA (avg confirmed at 67.3)

-- H: Average by service (must match vw_service_ranking)
SELECT
	d.service_name,
	ROUND(AVG(f.trend_value)::NUMERIC, 1) AS avg_trend
FROM	analytics.fact_trend_values f
JOIN	analytics.dim_service		d ON f.service_id = d.service_id
GROUP	BY d.service_name
ORDER	BY avg_trend DESC;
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


-- Geo coverage:
SELECT COUNT(DISTINCT geo_code) AS unique_geos FROM staging.google_trends_clean;
-- Expected: 51 (US + 50 States)

-- Confirm all expected geo codes are present:
SELECT geo_code FROM staging.google_trends_clean
GROUP BY geo_code ORDER BY geo_code;
-- Expected: US, US-AK, US-AL, US-AR, US-AZ ... US-WY


-- Analytical View Validation

-- View validation master query

-- Run all 6 row count checks at once:
SELECT 'vw_monthly_summary' AS view_name, COUNT(*) AS row_count FROM analytics.vw_monthly_summary
UNION ALL
SELECT 'vw_service_ranking', COUNT(*) AS row_count FROM analytics.vw_service_ranking
UNION ALL
SELECT 'vw_state_service_ranking', COUNT(*) AS row_count FROM analytics.vw_state_service_ranking
UNION ALL
SELECT 'vw_yoy_growth', COUNT(*) AS row_count FROM analytics.vw_yoy_growth
UNION ALL
SELECT 'vw_seasonality', COUNT(*) AS row_count FROM analytics.vw_seasonality
UNION ALL
SELECT 'vw_opportunity_score', COUNT(*) AS row_count FROM analytics.vw_opportunity_score
ORDER BY view_name;

-- Service ranking spot check
SELECT	state_rank, geo_code, avg_trend
FROM 	analytics.vw_state_service_ranking
WHERE 	service='Tree service'
ORDER	BY state_rank LIMIT 5;

-- YoY growth spot check
SELECT	service, avg_2021, avg_2024, pct_change, trend_direction
FROM	analytics.vw_yoy_growth
ORDER	BY pct_change DESC;


-- Performance Checks EXPLAIN and EXPLAIN ANALYZE

-- EXPLAIN 1 — service ranking view (most-used executive query)
EXPLAIN ANALYZE
SELECT 
	service,
	ROUND(AVG(trend_value)::NUMERIC, 1) AS avg_trend,
	DENSE_RANK() OVER (ORDER BY AVG(trend_value) DESC) AS demand_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE
GROUP BY service
ORDER BY demand_rank;
-- What to look for:
-- Seq Scan on staging.google_trends_clean is EXPECTED here.
-- The query aggregates the full 94,058 rows — no filter reduces the scan.
-- WindowAgg over 8 rows (one per service) is trivial.
-- Total actual time should be well under 200ms on a local machine.
-- If time is over 1 second, run: ANALYZE staging.google_trends_clean;


-- EXPLAIN 2 — state service ranking (partitioned window function)
EXPLAIN ANALYZE
SELECT	
	service, 
	geo_code,
	ROUND(AVG(trend_value)::NUMERIC, 1) AS avg_trend,
	DENSE_RANK() OVER ( PARTITION BY service ORDER BY AVG(trend_value) DESC
) AS state_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE AND geo_code <> 'US'
GROUP BY service, geo_code
ORDER BY service, state_rank;
-- What to look for:
-- idx_stg_geo may be used to filter out the US row quickly.
-- Sort + WindowAgg over 400 rows is trivial.
-- Seq Scan on the full staging table is still expected here —
-- the query uses most of the table regardless of the geo filter.


--EXPLAIN 3 — fact table join to dims (star schema query)
EXPLAIN ANALYZE
SELECT
	d.service_name,
	g.geo_code,
	g.state_name,
	f.trend_date,
	f.trend_value
FROM analytics.fact_trend_values f
JOIN analytics.dim_service d ON f.service_id = d.service_id
JOIN analytics.dim_geo g ON f.geo_id = g.geo_id
WHERE d.service_name = 'Tree service'
AND g.geo_code = 'US-CA'
ORDER BY f.trend_date;
-- What to look for:
-- Index Scan on idx_fact_service_id and idx_fact_geo_id EXPECTED.
-- Hash Join or Nested Loop to combine dim lookups — both are fine.
-- dim tables (8 and 51 rows) will always use Seq Scan — correct.
-- Result: ~262 rows (one per weekly date for Tree service in CA).
-- Total time should be under 10ms with indexes in place.


-- EXPLAIN 4 — monthly summary aggregation
EXPLAIN ANALYZE
SELECT 
	trend_year, 
	trend_month, 
	service, 
	geo_code, 
	AVG(trend_value)
FROM staging.google_trends_clean
WHERE is_partial = FALSE
GROUP BY trend_year, trend_month, service, geo_code
ORDER BY trend_year, trend_month;
-- What to look for:
-- Seq Scan expected — query touches all 94,058 rows.
-- HashAggregate for the GROUP BY across ~8,000 groups.
-- Sort on trend_year, trend_month at the end.
-- Total time under 300ms is acceptable on a local machine.


-- Update statistics for the query planner:
ANALYZE staging.google_trends_clean;
ANALYZE analytics.fact_trend_values;
ANALYZE analytics.dim_service;
ANALYZE analytics.dim_geo;
-- Or run across the entire database at once:
ANALYZE;

-- Verify planner statistics are current:
SELECT	
	relname, 
	n_live_tup, 
	last_analyze
FROM pg_stat_user_tables
WHERE schemaname IN ('staging', 'analytics')
ORDER BY schemaname, relname;
-- last_analyze should show today's date for all tables.
-- n_live_tup should show:
-- google_trends_clean → 94,058
-- fact_trend_values → 94,058
-- dim_service → 8
-- dim_geo → 51


-- List all project indexes
SELECT 	
	schemaname, 
	tablename, 
	indexname, 
	indexdef
FROM pg_indexes
WHERE schemaname IN ('staging', 'analytics')
ORDER BY schemaname, tablename, indexname;
-- Expected indexes:
-- staging | google_trends_clean | idx_stg_date | ON (trend_date)
-- staging | google_trends_clean | idx_stg_geo | ON (geo_code)
-- staging | google_trends_clean | idx_stg_service | ON (service)
-- analytics | fact_trend_values | idx_fact_date | ON (trend_date)
-- analytics | fact_trend_values | idx_fact_geo_id | ON (geo_id)
-- analytics | fact_trend_values | idx_fact_service_id| ON (service_id)
-- analytics | fact_trend_values | idx_fact_year_month| ON (trend_year, trend_month)


