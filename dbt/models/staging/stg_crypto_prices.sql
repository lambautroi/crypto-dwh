-- stg_crypto_prices.sql
-- Đọc từ raw.crypto_prices, giải nén JSON và cất đúng kiểu dữ liệu

{{ config(materialized='view', schema='staging') }}

WITH source AS (
    SELECT *
    FROM {{ source('raw', 'crypto_prices') }}
),

flattened AS (
    SELECT
        raw_json->>'id'                                              AS coin_id,
        raw_json->>'symbol'                                          AS symbol,
        raw_json->>'name'                                            AS name,
        (raw_json->>'current_price')::NUMERIC                        AS price,
        (raw_json->>'market_cap')::BIGINT                            AS market_cap,
        (raw_json->>'total_volume')::BIGINT                          AS volume,
        (raw_json->>'high_24h')::NUMERIC                             AS high_24h,
        (raw_json->>'low_24h')::NUMERIC                              AS low_24h,
        (raw_json->>'price_change_percentage_24h')::NUMERIC          AS pct_change_24h,
        (raw_json->>'price_change_percentage_7d_in_currency')::NUMERIC AS pct_change_7d,
        (raw_json->>'market_cap_rank')::INT                          AS market_cap_rank,
        (raw_json->>'circulating_supply')::NUMERIC                   AS circulating_supply,
        ingestion_timestamp,
        ingestion_date
    FROM source
)

-- Lọc bỏ các row không hợp lệ
SELECT *
FROM flattened
WHERE price IS NOT NULL
  AND price > 0
  AND market_cap IS NOT NULL
