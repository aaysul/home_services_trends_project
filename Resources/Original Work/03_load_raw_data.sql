-- File: sql/03_load_raw_data.sql
-- Project: home_services_trends
-- Purpose: create raw table and load source CSV
-- Source: services_trends_all_states_2021_2026_with_retries.csv
-- Expected rows: 94521

-- 1. Drop and recreate the raw table
DROP TABLE IF EXISTS raw.google_trends_services;

CREATE TABLE raw.google_trends_services(
	date					TEXT,
	"Junk removal"			TEXT,
	"isPartial"				TEXT,
	service					TEXT,
	geo						TEXT,
	"Tree service"			TEXT,
	"Pressure washing"		TEXT,
	"Gutter cleaning"		TEXT,
	"Window cleaning"		TEXT,
	"geoName"				TEXT,
	"Asphalt/concrete work"	TEXT,
	"Driveway sealing"		TEXT,
	"Soft washing"			TEXT
);

-- 2. Load the CSV (run from psql \copy prompt)
\copy raw.google_trends_services(
	date, "Junk removal", "isPartial", service, geo,
	"Tree service", "Pressure washing", "Gutter cleaning",
	"Window cleaning", "geoName", "Asphalt/concrete work",
	"Driveway sealing", "Soft washing"
)
FROM 
'E:/projects/data analytics/home-services-demand-trends-analysis/home_services_trends_project/data/services_trends_all_states_2021_2026_with_retries.csv'
WITH (
	FORMAT		CSV,
	HEADER		TRUE,
	DELIMITER	',',
	ENCODING	'UTF-8',
	NULL		''
);

-- 3. Validate
SELECT COUNT(*) AS imported_rows FROM raw.google_trends_service;

-- Expected: 94521

