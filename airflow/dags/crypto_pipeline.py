# crypto_pipeline.py
# DAG chạy mỗi ngày lúc 00:30 UTC:
#   1. Lấy dữ liệu từ CoinGecko
#   2. Lưu vào PostgreSQL (raw.crypto_prices)
#   3. Chạy dbt staging
#   4. Chạy dbt mart

import json
from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook

from etl.extract import fetch_all_coins

default_args = {
    "owner": "me",
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
}

with DAG(
    dag_id="crypto_pipeline",
    default_args=default_args,
    start_date=datetime(2025, 1, 1),
    schedule_interval="30 0 * * *",
    catchup=False,
    tags=["crypto"],
) as dag:

    # Bước 1 + 2: Lấy data từ API rồi lưu vào Postgres luôn
    def extract_and_load(**context):
        today = context["ds"]  # ví dụ "2025-01-15"
        print(f"Bắt đầu chạy pipeline cho ngày {today}")

        # Lấy dữ liệu từ CoinGecko
        coins = fetch_all_coins()
        print(f"Lấy được {len(coins)} coins")

        if len(coins) == 0:
            raise ValueError("Không lấy được dữ liệu!")

        # Lưu vào PostgreSQL
        hook = PostgresHook(postgres_conn_id="dwh_postgres")
        conn = hook.get_conn()
        cur = conn.cursor()

        count = 0
        for coin in coins:
            cur.execute(
                """
                INSERT INTO raw.crypto_prices (coin_id, symbol, raw_json, ingestion_date)
                VALUES (%s, %s, %s::jsonb, %s)
                ON CONFLICT (ingestion_date, coin_id) DO NOTHING
                """,
                (coin["id"], coin["symbol"], json.dumps(coin), today),
            )
            count += 1

        conn.commit()
        cur.close()
        conn.close()

        print(f"Đã lưu {count} rows vào raw.crypto_prices (ngày {today})")

    extract_load_task = PythonOperator(
        task_id="extract_and_load",
        python_callable=extract_and_load,
    )

    # Bước 3: dbt staging
    dbt_staging = BashOperator(
        task_id="dbt_staging",
        bash_command="cd /opt/airflow/dbt && dbt run --select staging --profiles-dir /opt/airflow/dbt",
    )

    # Bước 4: dbt mart
    dbt_mart = BashOperator(
        task_id="dbt_mart",
        bash_command="cd /opt/airflow/dbt && dbt run --select mart --profiles-dir /opt/airflow/dbt",
    )

    # Thứ tự chạy
    extract_load_task >> dbt_staging >> dbt_mart
