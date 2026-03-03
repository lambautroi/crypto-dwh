-- fact_daily_prices.sql
-- Giá của từng coin theo từng ngày
-- Chạy dưới dạng incremental: chỉ load ngày mới

{{ config(materialized='incremental', schema='mart', unique_key=['coin_id', 'date']) }}

SELECT
    coin_id,
    ingestion_date AS date,
    price,
    market_cap,
    volume
FROM {{ ref('stg_crypto_prices') }}

{% if is_incremental() %}
    WHERE ingestion_date > (SELECT MAX(date) FROM {{ this }})
{% endif %}
