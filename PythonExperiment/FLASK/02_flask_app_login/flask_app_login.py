#flask_app_login.py ; opdracht 2: registreren (signup), inloggen (login) en wachtwoord wijzigen met gesalte hash
# Poort 5555, standaard HTTPS met een zelfondertekend certificaat; USE_TLS=0 geeft gewone HTTP.
import hashlib
import hmac
import os
import sqlite3
from datetime import datetime

from flask import Flask, request, render_template_string

microweb_app = Flask(__name__)
db_name = os.environ.get("LOGIN_DB", "login.db")

PAGINA = """<html><head><title>Flask Login</title>
<style>body{background:rgb(180,210,222);font-family:sans-serif}</style></head><body>
<h1>{{ titel }}</h1><p><b>{{ melding }}</b></p>
{% if velden %}<form method="post">
{% for v in velden %}{{ v }}: <input name="{{ v }}" type="{{ 'password' if 'password' in v else 'text' }}"><br>{% endfor %}
<input type="submit" value="{{ titel }}"></form>{% endif %}
<p><a href="/signup">Signup</a> | <a href="/login">Login</a> | <a href="/change_password">Wachtwoord wijzigen</a></p>
</body></html>"""


def db():
    conn = sqlite3.connect(db_name)
    # tabel met klare tekst: enkel voor de demonstratie van de onveilige versie (v1)
    conn.execute(
        "CREATE TABLE IF NOT EXISTS USER_PLAIN (USERNAME TEXT PRIMARY KEY NOT NULL, PASSWORD TEXT NOT NULL)")
    # veilige tabel: salt + hash, aanmaakdatum, laatste login en aantal logins
    conn.execute(
        "CREATE TABLE IF NOT EXISTS USER_SECURE (USERNAME TEXT PRIMARY KEY NOT NULL, "
        "SALT TEXT NOT NULL, PASSWORD TEXT NOT NULL, ACCOUNT_CREATED TEXT NOT NULL, "
        "LAST_LOGIN TEXT, NUM_LOGINS INTEGER NOT NULL DEFAULT 0)")
    return conn


def maak_hash(password, salt_hex):
    return hashlib.pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt_hex), 200_000).hex()


def nu():
    return datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def maak_gebruiker(conn, username, password):
    salt = os.urandom(16).hex()
    conn.execute(
        "INSERT INTO USER_SECURE (USERNAME, SALT, PASSWORD, ACCOUNT_CREATED, NUM_LOGINS) VALUES (?,?,?,?,0)",
        (username, salt, maak_hash(password, salt), nu()))
    conn.commit()


def controleer_login(conn, username, password):
    rij = conn.execute("SELECT SALT, PASSWORD FROM USER_SECURE WHERE USERNAME=?", (username,)).fetchone()
    if rij and hmac.compare_digest(maak_hash(password, rij[0]), rij[1]):
        conn.execute("UPDATE USER_SECURE SET LAST_LOGIN=?, NUM_LOGINS=NUM_LOGINS+1 WHERE USERNAME=?",
                     (nu(), username))
        conn.commit()
        return True
    return False


# ---------- webformulieren (veilig: parameters in plaats van tekst in de SQL) ----------
@microweb_app.route("/")
def index():
    return render_template_string(PAGINA, titel="Flask Login App", melding="Kies hieronder een actie.", velden=None)


@microweb_app.route("/signup", methods=["GET", "POST"])
def signup():
    melding = ""
    if request.method == "POST":
        try:
            maak_gebruiker(db(), request.form["username"], request.form["password"])
            melding = "Account aangemaakt"
        except sqlite3.IntegrityError:
            melding = "Gebruikersnaam bestaat al"
    return render_template_string(PAGINA, titel="Signup", melding=melding, velden=["username", "password"])


@microweb_app.route("/login", methods=["GET", "POST"])
def login():
    melding = ""
    if request.method == "POST":
        ok = controleer_login(db(), request.form["username"], request.form["password"])
        melding = "Login gelukt" if ok else "Login mislukt"
    return render_template_string(PAGINA, titel="Login", melding=melding, velden=["username", "password"])


@microweb_app.route("/change_password", methods=["GET", "POST"])
def change_password():
    melding = ""
    if request.method == "POST":
        conn = db()
        u, oud, nieuw = request.form["username"], request.form["old_password"], request.form["new_password"]
        if controleer_login(conn, u, oud):
            salt = os.urandom(16).hex()
            conn.execute("UPDATE USER_SECURE SET SALT=?, PASSWORD=? WHERE USERNAME=?", (salt, maak_hash(nieuw, salt), u))
            conn.commit()
            melding = "Wachtwoord gewijzigd"
        else:
            melding = "Gebruikersnaam of oud wachtwoord is fout"
    return render_template_string(PAGINA, titel="Wachtwoord wijzigen", melding=melding,
                                  velden=["username", "old_password", "new_password"])


# ---------- API-endpoints uit de slides (testscript met curl) ----------
@microweb_app.route("/signup/v1", methods=["POST"])
def signup_v1():
    # BEWUST onveilig (wachtwoord in klare tekst), enkel ter demonstratie
    conn = db()
    try:
        conn.execute("INSERT INTO USER_PLAIN (USERNAME, PASSWORD) VALUES (?,?)",
                     (request.form["username"], request.form["password"]))
        conn.commit()
    except sqlite3.IntegrityError:
        return "Gebruikersnaam is al geregistreerd, maar onveilig\n"
    return "Signup gelukt, maar onveilig\n"


@microweb_app.route("/login/v1", methods=["POST"])
def login_v1():
    rij = db().execute("SELECT 1 FROM USER_PLAIN WHERE USERNAME=? AND PASSWORD=?",
                       (request.form["username"], request.form["password"])).fetchone()
    return "Login gelukt, maar onveilig\n" if rij else "Login mislukt\n"


@microweb_app.route("/signup/v2", methods=["POST"])
def signup_v2():
    try:
        maak_gebruiker(db(), request.form["username"], request.form["password"])
    except sqlite3.IntegrityError:
        return "Gebruikersnaam is al geregistreerd\n"
    return "Signup gelukt (gesalte hash)\n"


@microweb_app.route("/login/v2", methods=["POST"])
def login_v2():
    ok = controleer_login(db(), request.form["username"], request.form["password"])
    return "Login gelukt\n" if ok else "Login mislukt\n"


@microweb_app.route("/delete/all", methods=["DELETE"])
def delete_all():
    conn = db()
    conn.execute("DELETE FROM USER_PLAIN")
    conn.execute("DELETE FROM USER_SECURE")
    conn.commit()
    return "Alle records verwijderd\n"


if __name__ == "__main__":
    use_tls = os.environ.get("USE_TLS", "1") != "0"
    microweb_app.run(host="0.0.0.0", port=5555, ssl_context="adhoc" if use_tls else None)
