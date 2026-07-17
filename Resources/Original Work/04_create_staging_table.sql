-- File: sql/04_transform_staging.sql (Part 1 of 3)
-- Run while connected to home_services_trends as trends_user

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

DROP TABLE IF EXISTS staging.google_trends_clean;

CREATE TABLE staging.google_trends_clean(
	trend_date		DATE 		NOT NULL,
	service			VARCHAR(60)	NOT NULL,
	geo_code		VARCHAR(6)	NOT NULL,
	trend_value		SMALLINT,
	is_partial		BOOLEAN		NOT NULL DEFAULT FALSE,
	trend_year		SMALLINT	NOT NULL,
	trend_month		SMALLINT	NOT NULL,
	trend_quarter	SMALLINT	NOT NULL
);

-- Speed up staging --> analytics joins and filters
CREATE INDEX idx_stg_date ON staging.google_trends_clean (trend_date);
CREATE INDEX idx_stg_service ON staging.google_trends_clean (service);
CREATE INDEX idx_stg_geo ON staging.google_trends_clean (geo_code);

-- Verify indexes created:
SELECT indexname, indexdef
FROM   pg_indexes
WHERE  schemaname = 'staging'
AND	   tablename = 'google_trends_clean';

-- Verify structure:
SELECT	column_name, data_type, is_nullable
FROM	information_schema.columns
WHERE	table_schema = 'staging'
AND		table_name = 'google_trends_clean'
ORDER	BY ordinal_position;


