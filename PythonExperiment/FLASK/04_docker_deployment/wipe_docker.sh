#!/usr/bin/env bash
#wipe_docker.sh ; draait OP DE LABVM: verwijdert ALLES van de Flask-deployment op de CML Linux-server
# (containers, images, database-volume, venv-apps en de geclonede repo). Daarna kan deploy_docker.sh alles opnieuw opbouwen.
# Gebruik:  bash wipe_docker.sh        (vraagt eerst bevestiging)
#           bash wipe_docker.sh ja     (zonder vraag)
set -euo pipefail

SERVER="${SERVER:-192.168.210.50}"
SSH_PORT="${SSH_PORT:-2222}"
SSH_USER="${SSH_USER:-cisco}"
KEY="${KEY:-$HOME/.ssh/id_ed25519_deploy}"
REMOTE_DIR="${REMOTE_DIR:-/home/$SSH_USER/InfraCloud2627}"

# veiligheid: enkel een map onder /home mag verwijderd worden
case "$REMOTE_DIR" in
    /home/?*/?*) ;;
    *) echo "REMOTE_DIR '$REMOTE_DIR' lijkt niet veilig, gestopt." >&2; exit 1 ;;
esac

echo "Dit verwijdert op $SERVER: containers flask-app1/flask-app2, de images, het volume flask_login_data (= de database) en $REMOTE_DIR"
if [ "${1:-}" != "ja" ]; then
    read -r -p "Typ 'ja' om door te gaan: " antwoord
    [ "$antwoord" = "ja" ] || { echo "Afgebroken."; exit 1; }
fi

SSH=(ssh -i "$KEY" -p "$SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$SERVER")

"${SSH[@]}" "REMOTE_DIR='$REMOTE_DIR' bash -s" <<'REMOTE'
set -uo pipefail
echo "== containers stoppen en verwijderen"
sudo docker rm -f flask-app1 flask-app2 flask-app1b flask-app2b >/dev/null 2>&1 || true
echo "== venv-apps stoppen (indien actief)"
pkill -f 'venv/bin/python.*flask_app' 2>/dev/null || true
echo "== images verwijderen (ook het basisimage, zodat alles echt opnieuw wordt opgebouwd)"
sudo docker rmi -f flask-microweb flask-login python:3.12-slim >/dev/null 2>&1 || true
echo "== database-volume verwijderen"
sudo docker volume rm -f flask_login_data >/dev/null 2>&1 || true
echo "== repo op de server verwijderen"
rm -rf "$REMOTE_DIR"
echo
echo "== controle: alles moet leeg zijn"
echo "containers:"; sudo docker ps -a --format '   {{.Names}} {{.Status}}'
echo "images:";     sudo docker image ls --format '   {{.Repository}}:{{.Tag}}'
echo "volumes:";    sudo docker volume ls --format '   {{.Name}}'
echo "repo-map:";   ls -d "$REMOTE_DIR" 2>&1 | sed 's/^/   /'
REMOTE

echo "== extern: de apps horen nu NIET meer te antwoorden"
curl -s -m 5 -o /dev/null -w "   app1 http=%{http_code}\n" "http://$SERVER:8050/" || true
curl -sk -m 5 -o /dev/null -w "   app2 https=%{http_code}\n" "https://$SERVER:8555/login" || true
echo "wipe_docker.sh klaar. Herstel alles met: bash deploy_docker.sh"
