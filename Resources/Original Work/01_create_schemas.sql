-- -- First switch to the project database:
-- /c home_services_trends (PostgreSQL only)

-- Create the three layers:
CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;

-- Verify all three exist:
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name IN ('raw', 'staging', 'analytics')
ORDER BY schema_name

-- Expected result: 3 rows - analytics, raw, staging