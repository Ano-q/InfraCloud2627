# FLASK – Python venv, Flask & Docker (9 december)

Twee Flask-apps en de scripts om ze automatisch te deployen op een Linux-server in een CML-netwerk: eerst met een Python venv (voormiddag), daarna met Docker (namiddag).
Alle scripts staan in deze map; het bewijsmateriaal en de uitleg staan in het portfolio.

| Map | Wat | Waar uitvoeren |
|---|---|---|
| `01_flask_app/` | `flask_app.py` (poort 5050): datum/tijd, landkaart (Leaflet), weerbericht (Open-Meteo) | LABVM of server |
| `02_flask_app_login/` | `flask_app_login.py` (poort 5555, HTTPS): signup, login, wachtwoord wijzigen, `seed.py` | LABVM of server |
| `03_venv_deployment/` | `prep_venv.sh` (server) en `deploy_venv.sh` (LABVM) | LABVM → CML Linux-server |
| `04_docker_deployment/` | `prep_docker.sh` (server) en `deploy_docker.sh` (LABVM); de Dockerfiles staan bij de apps | LABVM → CML Linux-server |

Omgeving: CML Free 2.10.1 (VMware, lab "Flask Deploy Routed NAT"), server `ubuntu-te` (10.123.0.254) achter `router-1` (192.168.210.50).
Static PAT: `2222 → 22` (SSH), `8050 → 5050` (flask_app), `8555 → 5555` (flask_app_login). IOS reserveert zelf de poorten 5050 en 5555, daarom 8050 en 8555 aan de buitenkant.

## Snel starten (op de LABVM)
```bash
git clone https://github.com/Ano-q/InfraCloud2627.git && cd InfraCloud2627/PythonExperiment/FLASK
bash 03_venv_deployment/deploy_venv.sh        # voormiddag: venv
bash 04_docker_deployment/deploy_docker.sh    # namiddag: Docker (stopt de venv-apps, zelfde poorten)
```
Instellingen (`SERVER`, `SSH_PORT`, `KEY`, `BRANCH`, `REPO_URL`) zijn aan te passen met omgevingsvariabelen.

## Veiligheid
Geen wachtwoorden of sleutels in deze map. De deploy-sleutel `~/.ssh/id_ed25519_deploy` staat enkel op de LABVM.
`seed.py` gebruikt enkel testwaarden. `login.db`, `venv/`, `logs/` en `run/` staan in `.gitignore`.
