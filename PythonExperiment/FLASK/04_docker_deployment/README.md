# 04 – Docker-deployment (namiddag)

| Script | Waar | Wat |
|---|---|---|
| `prep_docker.sh` | op de server | maakt mappen, installeert `docker.io` indien nodig, activeert en start de Docker-service en controleert die (+ vrije schijfruimte) |
| `deploy_docker.sh` | op de LABVM | haalt de laatste versie uit GitHub, voert `prep_docker.sh` uit, bouwt beide images, verwijdert de oude containers en start nieuwe met poortmapping `5050:5050` en `5555:5555` |

| `deploy_docker_2instanties.sh` | op de LABVM | zoals `deploy_docker.sh`, maar elk image draait twee keer: `flask-app1`/`flask-app1b` (poorten 5050 en 5051) en `flask-app2`/`flask-app2b` (poorten 5555 en 5556); de twee login-instanties delen één database via `-v flask_login_data:/data` (extern 8050, 8051, 8555 en 8556) |
| `wipe_docker.sh` | op de LABVM | verwijdert alles op de server: containers, images, het database-volume en de geclonede repo (vraagt eerst bevestiging) |

Alles verwijderen en vanaf nul herstellen (enkel GitHub + de omgeving + één script):
```bash
bash 04_docker_deployment/wipe_docker.sh      # alles weg
bash 04_docker_deployment/deploy_docker.sh    # alles terug: clone, Docker-controle, build, containers, tests
```

De Dockerfiles staan bij de apps: `01_flask_app/Dockerfile` (image `flask-microweb`) en `02_flask_app_login/Dockerfile` (image `flask-login`).
Containers: `flask-app1` en `flask-app2` met `--restart unless-stopped`; de login-database staat in het volume `flask_login_data`.

```bash
bash 04_docker_deployment/deploy_docker.sh
```
Netwerkpad: client → `192.168.210.50:8050` (static PAT op router-1) → `10.123.0.254:5050` (hostpoort) → containerpoort 5050 → Flask.
Wijziging testen: pas een bestand aan, `git push`, voer `deploy_docker.sh` opnieuw uit en laad de pagina opnieuw.
