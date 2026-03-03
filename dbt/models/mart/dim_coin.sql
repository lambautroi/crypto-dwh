-- dim_coin.sql
-- Danh sách coins: mỗi coin xuất hiện lần đầu tiên nào

{{ config(materialized='table', schema='mart') }}

SELECT
    coin_id,
    symbol,
    MIN(ingestion_date) AS first_seen_date
FROM {{ ref('stg_crypto_prices') }}
GROUP BY coin_id, symbol
