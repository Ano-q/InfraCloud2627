#!/usr/bin/env bash
#deploy_docker.sh ; draait OP DE LABVM: deployt beide Flask-apps als Docker-containers op de CML Linux-server
# Volgorde: laatste versie uit GitHub -> prep_docker.sh -> images bouwen -> oude containers vervangen -> controle
set -euo pipefail

# ---- instellingen (aan te passen met omgevingsvariabelen als je lab anders is) ----
REPO_URL="${REPO_URL:-https://github.com/Ano-q/InfraCloud2627.git}"
BRANCH="${BRANCH:-main}"
SERVER="${SERVER:-192.168.210.50}"        # router-1 Ethernet0/0 (static PAT: 2222 -> SSH van de server)
SSH_PORT="${SSH_PORT:-2222}"
SSH_USER="${SSH_USER:-cisco}"
KEY="${KEY:-$HOME/.ssh/id_ed25519_deploy}"
REMOTE_DIR="${REMOTE_DIR:-/home/$SSH_USER/InfraCloud2627}"
EXT_APP1_PORT="${EXT_APP1_PORT:-8050}"    # static PAT 8050 -> serverpoort 5050 -> containerpoort 5050
EXT_APP2_PORT="${EXT_APP2_PORT:-8555}"    # static PAT 8555 -> serverpoort 5555 -> containerpoort 5555

SSH=(ssh -i "$KEY" -p "$SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$SERVER")

echo "== 1. Update uit GitHub, bouw de images en (her)start de containers op $SERVER"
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

# beide images bouwen (één Dockerfile per app); ongewijzigde lagen komen uit de cache
sudo docker build -q -t flask-microweb "$FLASK_DIR/01_flask_app"
sudo docker build -q -t flask-login    "$FLASK_DIR/02_flask_app_login"

# oude containers verwijderen als ze bestaan, daarna nieuwe starten
sudo docker rm -f flask-app1 flask-app2 >/dev/null 2>&1 || true
# poortmapping host:container (de static PAT van de router stuurt 8050 -> 5050 en 8555 -> 5555)
sudo docker run -d --name flask-app1 --restart unless-stopped -p 5050:5050 flask-microweb >/dev/null
sudo docker run -d --name flask-app2 --restart unless-stopped -p 5555:5555 \
    -v flask_login_data:/data flask-login >/dev/null
sleep 5

sudo docker ps --format '   container {{.Names}}  image {{.Image}}  poorten {{.Ports}}  {{.Status}}'
# interne controle: op de server zelf, via de gepubliceerde hostpoorten
curl -s -m 20 -o /dev/null -w "   intern app1 http=%{http_code}\n" http://127.0.0.1:5050/
curl -sk -m 10 -o /dev/null -w "   intern app2 https=%{http_code}\n" https://127.0.0.1:5555/login
REMOTE

echo "== 2. Externe controle via de router (static PAT)"
curl -s -m 30 -o /dev/null -w "   extern app1 http=%{http_code} (http://$SERVER:$EXT_APP1_PORT/)\n" "http://$SERVER:$EXT_APP1_PORT/"
curl -sk -m 10 -o /dev/null -w "   extern app2 https=%{http_code} (https://$SERVER:$EXT_APP2_PORT/login)\n" "https://$SERVER:$EXT_APP2_PORT/login"
echo "deploy_docker.sh klaar"
