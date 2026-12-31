"""Public Steam numbers for the games compared in ../213-benchmark.md.

Run from anywhere: python -I steam_numbers.py  (writes steam_numbers.csv here)

Reads only public endpoints, without a key: Steam's store browse API (name,
release, price, review summary), the current player count, and
steamcharts.com for the monthly peaks. The store's appreviews endpoint
answered with a redirect to the home page on 2026-12-31, so it is not used.
These are popularity proxies. None of them measures retention.
"""

import csv
import datetime
import json
import pathlib
import time
import urllib.parse
import urllib.request

APPS = [
    386180,  # Crossout
    285920,  # TerraTech
    2313330,  # TerraTech Worlds
    346010,  # Besiege
    301520,  # Robocraft
    632360,  # Risk of Rain 2
    1942280,  # Brotato
    1794680,  # Vampire Survivors
    1167630,  # Teardown
    667720,  # Red Faction Guerrilla Re-Mars-tered
    55110,  # Red Faction: Armageddon
    274500,  # Brigador
    3596700,  # TerraTech Legion
    1712100,  # Carmageddon: Rogue Shift
    1458140,  # Pacific Drive
    2427700,  # Backpack Battles
    383840,  # Nimbatus
]


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "benchmark-script"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def month(ms):
    return datetime.datetime.fromtimestamp(ms / 1000, datetime.timezone.utc).strftime("%Y-%m")


def day(seconds):
    return datetime.datetime.fromtimestamp(seconds, datetime.timezone.utc).strftime("%Y-%m-%d")


def store_items():
    request = {
        "ids": [{"appid": app} for app in APPS],
        "context": {"language": "english", "country_code": "IT"},
        "data_request": {"include_reviews": True, "include_release": True},
    }
    query = urllib.parse.urlencode({"input_json": json.dumps(request)})
    answer = get(f"https://api.steampowered.com/IStoreBrowseService/GetItems/v1/?{query}")
    return {item["id"]: item for item in answer["response"]["store_items"]}


def row(app, item):
    out = {"appid": app, "fetched": datetime.date.today().isoformat()}
    out["name"] = item.get("name", "not on the store")
    release = item.get("release", {})
    first = release.get("original_steam_release_date") or release.get("steam_release_date")
    out["released"] = day(first) if first else ""
    price = item.get("best_purchase_option", {})
    cents = price.get("original_price_in_cents") or price.get("final_price_in_cents")
    out["price_eur"] = "free" if item.get("is_free") else (int(cents) / 100 if cents else "")
    reviews = item.get("reviews", {}).get("summary_filtered", {})
    out["reviews"] = reviews.get("review_count", "")
    out["positive_pct"] = reviews.get("percent_positive", "")
    out["steam_score"] = reviews.get("review_score_label", "")
    try:
        out["players_now"] = get(
            "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/"
            f"?appid={app}"
        )["response"].get("player_count", "")
    except OSError as error:
        out["players_now"] = f"error: {error}"
    try:
        points = get(f"https://steamcharts.com/app/{app}/chart-data.json")
        peak = max(points, key=lambda point: point[1])
        out["peak"] = peak[1]
        out["peak_month"] = month(peak[0])
        recent = [point[1] for point in points if point[0] >= points[-1][0] - 30 * 86400e3]
        out["peak_last_30_days"] = max(recent)
        out["chart_ends"] = month(points[-1][0])
    except (OSError, ValueError, IndexError) as error:
        out["peak"] = f"error: {error}"
    return out


def main():
    items = store_items()
    rows = []
    for app in APPS:
        try:
            rows.append(row(app, items.get(app, {})))
        except (OSError, ValueError, KeyError) as error:
            rows.append({"appid": app, "name": f"error: {error}"})
        print(rows[-1])
        time.sleep(1)
    fields = [
        "appid", "name", "released", "price_eur", "reviews", "positive_pct", "steam_score",
        "players_now", "peak", "peak_month", "peak_last_30_days", "chart_ends", "fetched",
    ]
    target = pathlib.Path(__file__).with_name("steam_numbers.csv")
    with target.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
