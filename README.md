# crypto-dwh

Pipeline tự động lấy dữ liệu giá crypto từ CoinGecko, lưu vào PostgreSQL và xử lý bằng dbt.

## Tech stack

- **Apache Airflow** – lên lịch chạy pipeline mỗi ngày
- **PostgreSQL** – lưu trữ dữ liệu
- **dbt** – transform dữ liệu
- **Docker Compose** – chạy tất cả bằng 1 lệnh

## Kiến trúc

```
CoinGecko API → raw.crypto_prices → dbt staging → dbt mart
```

- **raw**: lưu JSON thô từ API
- **staging**: flatten JSON, cast đúng kiểu dữ liệu
- **mart**: bảng phân tích cuối cùng

## Các bảng mart

| Bảng | Mô tả |
|---|---|
| `dim_coin` | Danh sách coins |
| `fact_daily_prices` | Giá theo từng ngày |
| `daily_top_volume` | Top 10 coin volume cao nhất mỗi ngày |
| `seven_day_volatility` | Độ biến động giá 7 ngày |

## Cấu trúc thư mục

```
crypto-dwh/
├── docker-compose.yml
├── airflow/dags/crypto_pipeline.py   # DAG chính
├── etl/extract.py                    # Gọi CoinGecko API
├── dbt/models/
│   ├── staging/stg_crypto_prices.sql
│   └── mart/
│       ├── dim_coin.sql
│       ├── fact_daily_prices.sql
│       ├── daily_top_volume.sql
│       └── 7_day_volatility.sql
└── sql/init_schema.sql               # Tạo bảng ban đầu
```

## Chạy thử

```bash
git clone https://github.com/lambautroi/crypto-dwh.git
cd crypto-dwh
docker compose up -d
```

Truy cập Airflow UI: http://localhost:8080 (admin / admin)

Tạo Postgres connection tên `dwh_postgres` trong Airflow:
- Host: `postgres` | DB: `crypto_dwh` | User: `dwh` | Pass: `dwh`

Bật DAG `crypto_pipeline` là xong.

## Query mẫu

```sql
-- Top 10 coin hôm nay
SELECT * FROM mart.daily_top_volume WHERE date = CURRENT_DATE ORDER BY rank;

-- Coin biến động mạnh nhất tuần này
SELECT coin_id, symbol, volatility_7d
FROM mart.seven_day_volatility
ORDER BY volatility_7d DESC LIMIT 10;
```
