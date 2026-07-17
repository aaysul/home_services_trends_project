-- Check for the first 10 rows and validate columns and values
SELECT * FROM raw.google_trends_services LIMIT 10;

-- Count number of rows per service and validate 8 distinct services
SELECT DISTINCT service, COUNT(*) AS row_count
FROM raw.google_trends_services
GROUP BY service
ORDER BY service;

-- Check for the 463 null values in the date column
SELECT COUNT(*) AS null_date_rows
FROM raw.google_trends_services
WHERE date IS NULL OR date = '';

-- Check number of rows per geo location
SELECT geo, COUNT(*) AS row_count
FROM raw.google_trends_services
GROUP BY geo
ORDER BY geo
LIMIT 100;