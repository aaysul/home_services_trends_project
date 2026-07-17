-- ============================================================
-- File:    helper_D_growth.sql
-- Project: home_services_trends
-- Purpose: Compare 2021 vs 2024 demand per service to identify
--          growing, stable, and declining categories.
-- Source:  analytics.vw_yoy_growth
-- Export:  Copy result to exports/ as yoy_growth.csv
-- ============================================================

-- ── Full growth table (all 8 services) ───────────────────────
SELECT
    service,
    avg_2021,
    avg_2024,
    abs_change,
    pct_change,
    trend_direction
FROM analytics.vw_yoy_growth
ORDER BY pct_change DESC;

-- Expected output:
--  service                | avg_2021 | avg_2024 | abs_change | pct_change | trend_direction
--  -----------------------+----------+----------+------------+------------+----------------
--  Soft washing           |   1.0    |   2.2    |    1.2     |   +120.0   | Growing
--  Pressure washing       |  19.7    |  20.5    |    0.8     |    +4.1    | Stable
--  Asphalt/concrete work  |   0.7    |   0.7    |    0.0     |     0.0    | Stable
--  Junk removal           |  25.3    |  24.0    |   -1.3     |    -5.1    | Stable
--  Window cleaning        |  22.9    |  20.6    |   -2.3     |   -10.0    | Declining
--  Tree service           |  46.0    |  35.4    |  -10.6     |   -23.0    | Declining
--  Gutter cleaning        |  20.5    |  11.9    |   -8.6     |   -42.0    | Declining
--  Driveway sealing       |   7.6    |    1.9   |   -5.7     |   -75.0    | Declining

-- ── Growing services only ─────────────────────────────────────
SELECT service, avg_2021, avg_2024, pct_change
FROM   analytics.vw_yoy_growth
WHERE  trend_direction = 'Growing'
ORDER  BY pct_change DESC;

-- ── Stable services only ──────────────────────────────────────
SELECT service, avg_2021, avg_2024, pct_change
FROM   analytics.vw_yoy_growth
WHERE  trend_direction = 'Stable'
ORDER  BY pct_change DESC;

-- ── Declining services only ───────────────────────────────────
SELECT service, avg_2021, avg_2024, pct_change
FROM   analytics.vw_yoy_growth
WHERE  trend_direction = 'Declining'
ORDER  BY pct_change ASC;
