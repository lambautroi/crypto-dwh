-- 7_day_volatility.sql
-- Độ biến động giá trong 7 ngày gần nhất (dùng stddev)
-- Chỉ hiện những coin đã có đủ 7 ngày dữ liệu

{{ config(materialized='table', schema='mart') }}

SELECT date, coin_id, symbol, volatility_7d
FROM (
    SELECT
        f.date,
        f.coin_id,
        d.symbol,
        STDDEV_POP(f.price) OVER (
            PARTITION BY f.coin_id
            ORDER BY f.date
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) AS volatility_7d,
        COUNT(*) OVER (
            PARTITION BY f.coin_id
            ORDER BY f.date
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ) AS window_rows
    FROM {{ ref('fact_daily_prices') }} f
    LEFT JOIN {{ ref('dim_coin') }} d USING (coin_id)
) t
WHERE window_rows = 7
ORDER BY date DESC, volatility_7d DESC
