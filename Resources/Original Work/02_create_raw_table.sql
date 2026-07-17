-- File: sql/02_create_raw_table.sql
-- Run while connected to home_services_trends as trends_user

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

-- Verify the table was created:
SELECT	column_name, data_type
FROM 	information_schema.columns
WHERE 	table_schema = 'raw'
  AND	table_name = 'google_trends_services'
ORDER 	BY ordinal_position;

