-- ============================================================
-- File:    01_create_schemas.sql
-- Project: home_services_trends
-- Purpose: Create the three-layer schema architecture in the
--          home_services_trends database.
--
-- Run as:  postgres (superuser) or trends_user
-- Day:     Day 2
-- Next:    02_create_raw_table.sql
-- ============================================================

-- Switch to project database first:
-- \c home_services_trends

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;

-- Verify all three exist:
SELECT schema_name
FROM   information_schema.schemata
WHERE  schema_name IN ('raw', 'staging', 'analytics')
ORDER  BY schema_name;

-- Expected: 3 rows — analytics, raw, staging
