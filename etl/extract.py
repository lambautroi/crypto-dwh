# extract.py
# Gọi CoinGecko API và trả về danh sách coins

import time
import requests

BASE_URL = "https://api.coingecko.com/api/v3"


def fetch_all_coins():
    """Lấy top coins từ CoinGecko, tối đa 4 trang (khoảng 1000 coins)."""
    all_coins = []

    for page in range(1, 5):  # page 1 -> 4
        print(f"  Đang lấy trang {page}...")

        response = requests.get(
            f"{BASE_URL}/coins/markets",
            params={
                "vs_currency": "usd",
                "order": "market_cap_desc",
                "per_page": 250,
                "page": page,
                "sparkline": "false",
                "price_change_percentage": "24h,7d",
            },
            timeout=30,
        )

        # Bị rate limit thì báo lỗi để Airflow tự retry
        if response.status_code == 429:
            raise Exception("CoinGecko rate limit (429). Airflow sẽ retry sau.")

        response.raise_for_status()
        data = response.json()

        if not data:
            print(f"  Trang {page} trống, dừng lại.")
            break

        all_coins.extend(data)
        print(f"  Trang {page}: {len(data)} coins. Tổng: {len(all_coins)}")

        time.sleep(1)  # ngủ 1 giây để không bị block

    return all_coins


if __name__ == "__main__":
    # Test nhanh: python etl/extract.py
    coins = fetch_all_coins()
    print(f"\nTổng cộng: {len(coins)} coins")
    print("Ví dụ:", coins[0]["id"], "-", coins[0]["current_price"], "USD")
