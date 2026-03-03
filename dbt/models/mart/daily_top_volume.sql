-- daily_top_volume.sql
-- Top 10 coins có volume cao nhất mỗi ngày

{{ config(materialized='table', schema='mart') }}

SELECT date, coin_id, symbol, price, market_cap, volume, rn AS rank
FROM (
    SELECT
        f.date,
        f.coin_id,
        d.symbol,
        f.price,
        f.market_cap,
        f.volume,
        ROW_NUMBER() OVER (PARTITION BY f.date ORDER BY f.volume DESC NULLS LAST) AS rn
    FROM {{ ref('fact_daily_prices') }} f
    LEFT JOIN {{ ref('dim_coin') }} d USING (coin_id)
) t
WHERE rn <= 10
ORDER BY date DESC, rn
