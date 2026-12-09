# 01 – flask_app

Flask-microweb-app (poort 5050) met het IP van de client, datum en tijd, een landkaart (Leaflet/OpenStreetMap) en het actuele weer (Open-Meteo).
Het weer heeft een timeout van 3 s (ThreadPoolExecutor) en een cache van 10 minuten, zodat de pagina niet blokkeert zonder internet.

| Bestand | Wat |
|---|---|
| `flask_app.py` | de app |
| `templates/index.html`, `static/style.css` | pagina en stijl |
| `requirements.txt` | Flask en requests |
| `Dockerfile`, `.dockerignore` | image voor de Docker-deployment |

```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
python3 flask_app.py            # http://<ip>:5050/
```
