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

-- View 1: vw_monthly_summary
CREATE OR REPLACE VIEW analytics.vw_monthly_summary AS
SELECT s.trend_year, s.trend_month, s.trend_quarter, s.service, s.geo_code,
	COUNT (*) 								AS week_count,
	ROUND(AVG(s.trend_value)::NUMERIC, 1)	AS avg_trend,
	MAX(s.trend_value)						AS max_trend,
	MIN(s.trend_value)						AS min_trend
FROM staging.google_trends_clean s
WHERE s.is_partial = FALSE
GROUP BY s.trend_year, s.trend_month, s.trend_quarter, s.service, s.geo_code
ORDER BY s.trend_year, s.trend_month, s.service, s.geo_code;


-- View 2: vw_service_ranking
CREATE OR REPLACE VIEW analytics.vw_service_ranking AS
SELECT 	service,
		ROUND(AVG(trend_value)::NUMERIC, 1)					AS avg_trend,
		MAX(trend_value)									AS peak_trend,
		MIN(trend_value)									AS floor_trend,
		COUNT(*)											AS total_weeks,
		DENSE_RANK() OVER (ORDER BY AVG(trend_value) DESC)	AS demand_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE
GROUP BY service
ORDER BY demand_rank;
-- Expected: Tree service 40.6 rank 1 → Asphalt/concrete work 0.6 rank 8

-- View 3: vw_state_service_ranking
CREATE OR REPLACE VIEW analytics.vw_state_service_ranking AS
SELECT service, geo_code,
	ROUND(AVG(trend_value)::NUMERIC, 1)			AS avg_trend,
	MAX(trend_value)							AS peak_trend,
	COUNT(*)									AS total_weeks,
	DENSE_RANK() OVER(
			PARTITION BY service
			ORDER BY AVG(trend_value) DESC
	)											AS state_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE AND geo_code <> 'US'
GROUP BY service, geo_code
ORDER BY service, state_rank;
-- Expected: US-CA rank 1 for Tree service (avg 67.3)

-- View 4: vw_yoy_growth
CREATE OR REPLACE VIEW analytics.vw_yoy_growth AS
WITH base AS (
	SELECT service,
		ROUND(AVG(trend_value) FILTER (WHERE trend_year = 2021) ::NUMERIC, 1) AS avg_2021,
		ROUND(AVG(trend_value) FILTER (WHERE trend_year = 2024) ::NUMERIC, 1) AS avg_2024
	FROM staging.google_trends_clean
	WHERE is_partial = FALSE AND geo_code <> 'US' AND trend_year IN (2021, 2024)
	GROUP BY service
)
SELECT service, avg_2021, avg_2024,
	ROUND((avg_2024 - avg_2021):: NUMERIC, 1) 							AS abs_change,
	ROUND(((avg_2024 - avg_2021)/NULLIF(avg_2021, 0)*100):: NUMERIC, 1) AS pct_change,
	CASE 	WHEN avg_2024 > avg_2021 * 1.10 THEN 'Growing'
			WHEN avg_2024 < avg_2021 * 0.90 THEN 'Declining'
			ELSE 'Stable'
	END																	AS trend_direction
FROM base
ORDER BY pct_change DESC;
-- Expected: Soft washing +120% Growing | Driveway sealing -75% Declining

-- View 5: vw_seasonality
CREATE OR REPLACE VIEW analytics.vw_seasonality AS
SELECT service, trend_month,
	TO_CHAR(TO_DATE(trend_month::TEXT, 'MM'), 'Month')		AS month_name,
	ROUND(AVG(trend_value)::NUMERIC, 1) 					AS avg_trend,
	MAX(trend_value)										AS peak_trend,
	DENSE_RANK() OVER(
		PARTITION BY service ORDER BY AVG(trend_value) DESC
	)														AS peak_rank
FROM staging.google_trends_clean
WHERE is_partial = FALSE AND geo_code <> 'US'
GROUP BY service, trend_month
ORDER BY service, trend_month;

-- Expected: Junk removal peaks June (avg 33.0) | Gutter cleaning peaks Oct-Nov

-- View 6: vw_opportunity_score
CREATE OR REPLACE VIEW analytics.vw_opportunity_score AS
WITH base AS (
	SELECT service, geo_code,
		ROUND(AVG(trend_value)::NUMERIC, 1)				AS avg_trend,
		ROUND(STDDEV(trend_value)::NUMERIC, 1)			AS stddev_trend,
		COUNT(*)										AS week_count
	FROM staging.google_trends_clean
	WHERE is_partial = FALSE AND geo_code <> 'US'
	GROUP BY service, geo_code
),
scored AS (
	SELECT *,
		ROUND(GREATEST(0, 1-(stddev_trend/NULLIF(avg_trend, 0)))::NUMERIC, 3) 		AS stability_score,
		ROUND(avg_trend * GREATEST(0, 1-(stddev_trend/NULLIF(avg_trend, 0))), 3)	AS opportunity_score
	FROM base
)
SELECT *,
	DENSE_RANK() OVER(ORDER BY opportunity_score DESC) 								AS overall_rank,
	DENSE_RANK() OVER(PARTITION BY service ORDER BY opportunity_score DESC)			AS rank_within_service
FROM scored
ORDER BY opportunity_score DESC;

-- Expected top: Tree service US-CA rank 1

-- Validation
SELECT table_name 
FROM information_schema.views 
WHERE table_schema = 'analytics' 
ORDER BY table_name;
-- Expected: 6 rows

SELECT COUNT(*) FROM analytics.vw_service_ranking;				-- Expected: 8 rows
SELECT COUNT(*) FROM analytics.vw_state_service_ranking;		-- Expected: 352 rows
SELECT COUNT(*) FROM analytics.vw_yoy_growth;					-- Expected: 8 rows
SELECT COUNT(*) FROM analytics.vw_seasonality;					-- Expected: 96 rows
SELECT 	COUNT(*), 
		COUNT(*) FILTER (WHERE overall_rank IS NULL) as nulls
FROM	analytics.vw_opportunity_score; 						-- Expected: 352 rows, 0 nulls
