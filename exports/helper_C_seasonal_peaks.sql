-- ============================================================
-- File:    helper_C_seasonal_peaks.sql
-- Project: home_services_trends
-- Purpose: Identify the single peak month for each service
--          and show the full monthly demand profile.
-- Source:  analytics.vw_seasonality
-- Export:  Copy result to exports/ as seasonal_peaks.csv
-- ============================================================

-- ── Peak month per service ────────────────────────────────────
SELECT
    service,
    trend_month,
    month_name,
    avg_trend        AS peak_avg_trend
FROM analytics.vw_seasonality
WHERE peak_rank = 1
ORDER BY avg_trend DESC;

-- Expected output:
--  service                | trend_month | month_name | peak_avg_trend
--  -----------------------+-------------+------------+---------------
--  Pressure washing       |      6      | June       |     34.4
--  Junk removal           |      6      | June       |     33.0
--  Tree service           |      4      | April      |     ~peak
--  Window cleaning        |      5      | May        |     ~peak
--  Gutter cleaning        |     10      | October    |     ~peak
--  Soft washing           |      6      | June       |     ~peak
--  Driveway sealing       |      6      | June       |     ~peak
--  Asphalt/concrete work  |      6      | June       |     ~peak

-- ── Full monthly profile for a specific service ───────────────
-- SELECT trend_month, month_name, avg_trend, peak_rank
-- FROM   analytics.vw_seasonality
-- WHERE  service = 'Junk removal'
-- ORDER  BY trend_month;
--
-- Junk removal profile:
--  month | month_name | avg_trend | peak_rank
--    1   | January    |   18.0    |    12   (lowest)
--    2   | February   |   20.9    |    11
--    3   | March      |   26.5    |    10
--    4   | April      |   29.0    |     7
--    5   | May        |   31.0    |     4
--    6   | June       |   33.0    |     1   (peak)
--    7   | July       |   32.5    |     2
--    8   | August     |   32.3    |     3
--    9   | September  |   28.8    |     8
--   10   | October    |   26.1    |     9
--   11   | November   |   25.0    |    10
--   12   | December   |   21.1    |    11

-- ── Off-peak months per service (bottom 3) ───────────────────
-- SELECT service, trend_month, month_name, avg_trend, peak_rank
-- FROM   analytics.vw_seasonality
-- WHERE  peak_rank >= 10
-- ORDER  BY service, peak_rank DESC;
