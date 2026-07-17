-- ============================================================
-- File:    helper_A_top_services.sql
-- Project: home_services_trends
-- Purpose: Rank all 8 services by average national demand.
-- Source:  analytics.vw_service_ranking
-- Export:  Copy result to exports/ as top_services.csv
-- ============================================================

SELECT
    demand_rank,
    service,
    avg_trend,
    peak_trend,
    floor_trend,
    total_weeks
FROM analytics.vw_service_ranking
ORDER BY demand_rank;

-- Expected output:
--  demand_rank | service                | avg_trend | peak_trend
--  ------------+------------------------+-----------+-----------
--       1      | Tree service           |   40.6    |    100
--       2      | Junk removal           |   27.6    |    100
--       3      | Window cleaning        |   23.5    |    100
--       4      | Pressure washing       |   23.3    |    100
--       5      | Gutter cleaning        |   17.7    |    100
--       6      | Driveway sealing       |    4.6    |    100
--       7      | Soft washing           |    3.1    |    100
--       8      | Asphalt/concrete work  |    0.6    |    100
