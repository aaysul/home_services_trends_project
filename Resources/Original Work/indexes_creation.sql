-- Speed up staging --> analytics joins and filters
CREATE INDEX idx_stg_date ON staging.google_trends_clean (trend_date);
CREATE INDEX idx_stg_service ON staging.google_trends_clean (service);
CREATE INDEX idx_stg_geo ON staging.google_trends_clean (geo_code);

-- Verify indexes created:
SELECT indexname, indexdef
FROM   pg_indexes
WHERE  schemaname = 'staging'
AND	   tablename = 'google_trends_clean';