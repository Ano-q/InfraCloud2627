# 03 – venv-deployment (voormiddag)

| Script | Waar | Wat |
|---|---|---|
| `prep_venv.sh` | op de server | maakt `logs/` en `run/`, installeert `python3-venv` en `pip` indien nodig, maakt één venv per app en installeert `requirements.txt` |
| `deploy_venv.sh` | op de LABVM | haalt de laatste versie uit GitHub op de server, voert `prep_venv.sh` uit, stopt de oude apps, start beide apps in hun venv en test intern en extern |

Voorwaarden (eenmalig): op de server `git` en `sudo` zonder wachtwoord voor `cisco`; op de LABVM de sleutel `~/.ssh/id_ed25519_deploy`, waarvan de publieke sleutel in `authorized_keys` van de server staat.

```bash
bash 03_venv_deployment/deploy_venv.sh
```
De scripts zijn herhaalbaar: een tweede run maakt niets opnieuw aan. Logs staan op de server in `PythonExperiment/FLASK/logs/`.
