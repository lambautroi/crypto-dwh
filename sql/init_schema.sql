-- init_schema.sql
-- Chạy tự động lần đầu khi khởi PostgreSQL
-- Tạo user, database và bảng cần thiết cho project

-- 1. Tạo users và databases
CREATE USER airflow WITH PASSWORD 'airflow';
CREATE DATABASE airflow OWNER airflow;

CREATE USER dwh WITH PASSWORD 'dwh';
CREATE DATABASE crypto_dwh OWNER dwh;

\connect crypto_dwh dwh

-- 2. Tạo schemas (3 tầng của data warehouse)
CREATE SCHEMA IF NOT EXISTS raw;       -- Raw JSON blobs from API
CREATE SCHEMA IF NOT EXISTS staging;   -- Flattened + typed (dbt views)
CREATE SCHEMA IF NOT EXISTS mart;      -- Analytics-ready tables (dbt)

-- raw: lưu JSON thô từ API
-- staging: dbt làm sạch và flatten JSON
-- mart: bảng phân tích cuối cùng

-- 3. Bảng raw: lưu JSON gốc từ CoinGecko
-- Mỗi ngày mỗi coin là 1 row, không được trùng
CREATE TABLE IF NOT EXISTS raw.crypto_prices (
    id                  BIGSERIAL    PRIMARY KEY,
    coin_id             TEXT         NOT NULL,
    symbol              TEXT,
    raw_json            JSONB        NOT NULL,
    ingestion_timestamp TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    ingestion_date      DATE         NOT NULL DEFAULT CURRENT_DATE,

    CONSTRAINT uq_raw_date_coin UNIQUE (ingestion_date, coin_id)
);

CREATE INDEX IF NOT EXISTS idx_raw_ingestion_date ON raw.crypto_prices (ingestion_date);
CREATE INDEX IF NOT EXISTS idx_raw_coin_id        ON raw.crypto_prices (coin_id);

-- 4. Bảng mart: dbt sẽ tự tạo/cập nhật, tạo sẵn ở đây để tránh lỗi FK

-- dim_coin: thông tin cơ bản của từng coin
CREATE TABLE IF NOT EXISTS mart.dim_coin (
    coin_id         TEXT    PRIMARY KEY,
    symbol          TEXT    NOT NULL,
    first_seen_date DATE    NOT NULL
);

-- fact_daily_prices: giá theo từng ngày
CREATE TABLE IF NOT EXISTS mart.fact_daily_prices (
    coin_id     TEXT        NOT NULL REFERENCES mart.dim_coin (coin_id),
    date        DATE        NOT NULL,
    price       NUMERIC(20, 8),
    market_cap  NUMERIC(30, 2),
    volume      NUMERIC(30, 2),

    PRIMARY KEY (coin_id, date)
);

CREATE INDEX IF NOT EXISTS idx_fact_date    ON mart.fact_daily_prices (date);
CREATE INDEX IF NOT EXISTS idx_fact_coin_id ON mart.fact_daily_prices (coin_id);

-- daily_top_volume: top 10 coin theo volume mỗi ngày
CREATE TABLE IF NOT EXISTS mart.daily_top_volume (
    date        DATE            NOT NULL,
    rank        INT             NOT NULL,
    coin_id     TEXT            NOT NULL,
    symbol      TEXT,
    volume      NUMERIC(30, 2),
    price       NUMERIC(20, 8),
    market_cap  NUMERIC(30, 2),
    PRIMARY KEY (date, rank)
);

-- 7_day_volatility: độ biến động 7 ngày
CREATE TABLE IF NOT EXISTS mart.seven_day_volatility (
    date            DATE            NOT NULL,
    coin_id         TEXT            NOT NULL,
    symbol          TEXT,
    volatility_7d   NUMERIC(20, 8),
    PRIMARY KEY (date, coin_id)
);

-- 5. Phân quyền cho user dwh
GRANT USAGE  ON SCHEMA raw, staging, mart TO dwh;
GRANT ALL    ON ALL TABLES    IN SCHEMA raw, staging, mart TO dwh;
GRANT ALL    ON ALL SEQUENCES IN SCHEMA raw, staging, mart TO dwh;

ALTER DEFAULT PRIVILEGES IN SCHEMA raw, staging, mart GRANT ALL ON TABLES    TO dwh;
ALTER DEFAULT PRIVILEGES IN SCHEMA raw, staging, mart GRANT ALL ON SEQUENCES TO dwh;

