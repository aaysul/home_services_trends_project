-- ============================================================
-- File:    helper_B_top_states.sql
-- Project: home_services_trends
-- Purpose: Rank all 50 states by average demand across all
--          services combined.
-- Source:  analytics.vw_state_service_ranking
-- Export:  Copy result to exports/ as top_states.csv
-- ============================================================

SELECT
    geo_code,
    ROUND(AVG(avg_trend)::NUMERIC, 1)               AS overall_avg,
    DENSE_RANK() OVER (ORDER BY AVG(avg_trend) DESC) AS overall_state_rank
FROM analytics.vw_state_service_ranking
GROUP BY geo_code
ORDER BY overall_state_rank
LIMIT 10;

-- Expected top 10:
--  geo_code | overall_avg | overall_state_rank
--  ---------+-------------+-------------------
--  US-CA    |    39.6     |         1
--  US-FL    |    39.3     |         2
--  US-GA    |    34.8     |         3
--  US-PA    |    34.5     |         4
--  US-NC    |    32.9     |         5
--  US-MO    |    31.9     |         6
--  US-TX    |    30.8     |         7
--  US-NY    |    30.3     |         8
--  US-TN    |    30.0     |         9
--  US-MA    |    29.1     |        10

-- ── All 50 states ranked (remove LIMIT for full list) ────────
-- SELECT
--     geo_code,
--     ROUND(AVG(avg_trend)::NUMERIC, 1)               AS overall_avg,
--     DENSE_RANK() OVER (ORDER BY AVG(avg_trend) DESC) AS overall_state_rank
-- FROM analytics.vw_state_service_ranking
-- GROUP BY geo_code
-- ORDER BY overall_state_rank;

-- ── Top state per service ─────────────────────────────────────
-- SELECT service, geo_code, avg_trend
-- FROM   analytics.vw_state_service_ranking
-- WHERE  state_rank = 1
-- ORDER  BY avg_trend DESC;
