#!/usr/bin/env bash
#deploy_docker_2instanties.sh ; draait OP DE LABVM: deployt beide Flask-apps in Docker, elk in TWEE instanties van hetzelfde image
# De twee login-instanties delen dezelfde database (hetzelfde volume, via docker run -v).
# Volgorde: laatste versie uit GitHub -> prep_docker.sh -> images bouwen -> alle oude containers vervangen -> controle
#
#   instantie     container    hostpoort -> containerpoort   extern via static PAT (router)
#   app1          flask-app1   5050 -> 5050                  8050
#   app1 (kopie)  flask-app1b  5051 -> 5050                  8051
#   app2          flask-app2   5555 -> 5555                  8555
#   app2 (kopie)  flask-app2b  5556 -> 5555                  8556
#
# Vereist op router-1 (eenmalig, staat al in het lab):
#   ip nat inside source static tcp 10.123.0.254 5051 interface Ethernet0/0 8051
#   ip nat inside source static tcp 10.123.0.254 5556 interface Ethernet0/0 8556
set -euo pipefail

# ---- instellingen (aan te passen met omgevingsvariabelen als je lab anders is) ----
REPO_URL="${REPO_URL:-https://github.com/Ano-q/InfraCloud2627.git}"
BRANCH="${BRANCH:-main}"
SERVER="${SERVER:-192.168.210.50}"
SSH_PORT="${SSH_PORT:-2222}"
SSH_USER="${SSH_USER:-cisco}"
KEY="${KEY:-$HOME/.ssh/id_ed25519_deploy}"
REMOTE_DIR="${REMOTE_DIR:-/home/$SSH_USER/InfraCloud2627}"

SSH=(ssh -i "$KEY" -p "$SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$SERVER")

echo "== 1. Update uit GitHub, bouw de images en start 2 x 2 containers op $SERVER"
"${SSH[@]}" "REPO_URL='$REPO_URL' BRANCH='$BRANCH' REMOTE_DIR='$REMOTE_DIR' bash -s" <<'REMOTE'
set -euo pipefail
FLASK_DIR="$REMOTE_DIR/PythonExperiment/FLASK"

# laatste versie uit GitHub: de eerste keer klonen, daarna ophalen en gelijkzetten met GitHub
if [ -d "$REMOTE_DIR/.git" ]; then
    git -C "$REMOTE_DIR" fetch --quiet --depth 1 origin "$BRANCH"
    git -C "$REMOTE_DIR" reset --quiet --hard FETCH_HEAD
else
    git clone --quiet --depth 1 --branch "$BRANCH" "$REPO_URL" "$REMOTE_DIR"
fi
echo "   versie: $(git -C "$REMOTE_DIR" log --oneline -1)"

# Docker geïnstalleerd, service geactiveerd, gestart en gecontroleerd
bash "$FLASK_DIR/04_docker_deployment/prep_docker.sh"

# de venv-deployment gebruikt dezelfde hostpoorten: eerst stoppen
for pf in "$FLASK_DIR"/run/app1.pid "$FLASK_DIR"/run/app2.pid; do
    [ -f "$pf" ] && kill "$(cat "$pf")" 2>/dev/null || true
    rm -f "$pf"
done
pkill -f 'venv/bin/python.*flask_app' 2>/dev/null || true

# beide images bouwen (één Dockerfile per app); elk image wordt twee keer gebruikt
sudo docker build -q -t flask-microweb "$FLASK_DIR/01_flask_app"
sudo docker build -q -t flask-login    "$FLASK_DIR/02_flask_app_login"

# alle oude containers verwijderen (ook de tweede instanties), daarna nieuwe starten
sudo docker rm -f flask-app1 flask-app1b flask-app2 flask-app2b >/dev/null 2>&1 || true

# app1: 2 instanties van image flask-microweb (andere naam, andere hostpoort, zelfde containerpoort)
sudo docker run -d --name flask-app1  --restart unless-stopped -p 5050:5050 flask-microweb >/dev/null
sudo docker run -d --name flask-app1b --restart unless-stopped -p 5051:5050 flask-microweb >/dev/null
# app2: 2 instanties van image flask-login; -v koppelt hetzelfde volume aan /data = ze delen één database
sudo docker run -d --name flask-app2  --restart unless-stopped -p 5555:5555 -v flask_login_data:/data flask-login >/dev/null
sudo docker run -d --name flask-app2b --restart unless-stopped -p 5556:5555 -v flask_login_data:/data flask-login >/dev/null
sleep 6

sudo docker ps --format '   container {{.Names}}  image {{.Image}}  poorten {{.Ports}}  {{.Status}}'
# interne controle: op de server zelf, via de gepubliceerde hostpoorten
for p in 5050 5051; do curl -s -m 20 -o /dev/null -w "   intern app1 poort $p http=%{http_code}\n" "http://127.0.0.1:$p/"; done
for p in 5555 5556; do curl -sk -m 10 -o /dev/null -w "   intern app2 poort $p https=%{http_code}\n" "https://127.0.0.1:$p/login"; done
echo "   volumes die de containers delen:"
for c in flask-app2 flask-app2b; do echo -n "     $c -> "; sudo docker inspect -f '{{range .Mounts}}{{.Name}} op {{.Destination}}{{end}}' "$c"; done
REMOTE

echo "== 2. Externe controle via de router (static PAT)"
for p in 8050 8051; do curl -s -m 30 -o /dev/null -w "   extern app1 http=%{http_code} (http://$SERVER:$p/)\n" "http://$SERVER:$p/"; done
for p in 8555 8556; do curl -sk -m 10 -o /dev/null -w "   extern app2 https=%{http_code} (https://$SERVER:$p/login)\n" "https://$SERVER:$p/login"; done
echo "deploy_docker_2instanties.sh klaar"
