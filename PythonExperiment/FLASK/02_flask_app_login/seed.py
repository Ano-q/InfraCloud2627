#seed.py ; vult login.db met twee testgebruikers (enkel testwaarden, geen echte wachtwoorden)
import flask_app_login as app

conn = app.db()
for gebruiker, wachtwoord in [("alice", "Alice#2026"), ("bob", "Bob#2026")]:
    try:
        app.maak_gebruiker(conn, gebruiker, wachtwoord)
        print("aangemaakt:", gebruiker)
    except app.sqlite3.IntegrityError:
        print("bestaat al:", gebruiker)
