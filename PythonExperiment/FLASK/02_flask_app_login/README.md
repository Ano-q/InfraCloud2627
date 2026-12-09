# 02 – flask_app_login

Flask-app (poort 5555, HTTPS met een zelfondertekend certificaat) met signup, login en wachtwoord wijzigen.
Wachtwoorden worden opgeslagen als gesalte hash (pbkdf2-sha256) in SQLite, samen met `account_created`, `last_login` en `num_logins`.
Alle SQL gebruikt parameters (`?`), dus geen SQL-injectie.

| Bestand | Wat |
|---|---|
| `flask_app_login.py` | de app: formulieren `/signup`, `/login`, `/change_password` en de API's `/signup/v1`, `/login/v1` (onveilig, klare tekst), `/signup/v2`, `/login/v2` (veilig), `DELETE /delete/all` |
| `seed.py` | maakt twee testgebruikers (alice, bob) aan |
| `requirements.txt` | Flask en cryptography (nodig voor het zelfondertekende certificaat) |
| `Dockerfile`, `.dockerignore` | image voor de Docker-deployment (database in volume `/data`) |

```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
python3 seed.py && python3 flask_app_login.py          # https://<ip>:5555/login
USE_TLS=0 python3 flask_app_login.py                   # gewone HTTP
curl -k -X POST -F username=usersec -F password=123951 https://127.0.0.1:5555/signup/v2   # test (zie slides)
```
