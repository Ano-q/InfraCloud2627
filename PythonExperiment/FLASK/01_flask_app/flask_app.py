#flask_app.py ; opdracht 1: Flask microweb-app met datum/tijd, landkaart en weerbericht
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FutTimeout
from datetime import datetime

import requests
from flask import Flask, render_template

microweb_app = Flask(__name__)

# locatie voor kaart en weer (Brussel); aan te passen
LAT, LON, PLAATS = 50.8503, 4.3517, "Brussel"

WEER_URL = "https://api.open-meteo.com/v1/forecast"
WEER_TIMEOUT = 3        # seconden: zonder internet blokkeert de pagina anders ongeveer 20 s
WEER_CACHE_TTL = 600    # 10 minuten
_cache = {"ts": 0.0, "data": None}
_pool = ThreadPoolExecutor(max_workers=2)


def haal_weer_op():
    r = requests.get(
        WEER_URL,
        params={"latitude": LAT, "longitude": LON, "current_weather": "true"},
        timeout=WEER_TIMEOUT,
    )
    r.raise_for_status()
    cw = r.json()["current_weather"]
    return {"temp": cw["temperature"], "wind": cw["windspeed"], "tijd": cw["time"]}


def get_weer():
    """Weer met cache (10 min) en harde timeout (3 s) via een ThreadPoolExecutor."""
    nu = time.time()
    if _cache["data"] and nu - _cache["ts"] < WEER_CACHE_TTL:
        return _cache["data"]
    toekomst = _pool.submit(haal_weer_op)
    try:
        data = toekomst.result(timeout=WEER_TIMEOUT)
        _cache.update(ts=nu, data=data)
        return data
    except (FutTimeout, Exception):
        return _cache["data"]  # oude waarde, of None als er geen internet is


@microweb_app.route("/")
def main():
    return render_template(
        "index.html",
        nu=datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        weer=get_weer(),
        lat=LAT, lon=LON, plaats=PLAATS,
    )


if __name__ == "__main__":
    microweb_app.run(host="0.0.0.0", port=5050)
