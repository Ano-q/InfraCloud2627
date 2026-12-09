#!/usr/bin/env bash
#deploy_venv.sh ; draait OP DE LABVM: deployt beide Flask-apps met venv op de CML Linux-server
# Volgorde: laatste versie uit GitHub -> prep_venv.sh -> oude apps stoppen -> beide apps starten -> controle
set -euo pipefail

# ---- instellingen (aan te passen met omgevingsvariabelen als je lab anders is) ----
REPO_URL="${REPO_URL:-https://github.com/Ano-q/InfraCloud2627.git}"
BRANCH="${BRANCH:-main}"
SERVER="${SERVER:-192.168.210.50}"        # router-1 Ethernet0/0 (static PAT: 2222 -> SSH van de server)
SSH_PORT="${SSH_PORT:-2222}"
SSH_USER="${SSH_USER:-cisco}"
KEY="${KEY:-$HOME/.ssh/id_ed25519_deploy}"
REMOTE_DIR="${REMOTE_DIR:-/home/$SSH_USER/InfraCloud2627}"
EXT_APP1_PORT="${EXT_APP1_PORT:-8050}"    # static PAT 8050 -> server 5050
EXT_APP2_PORT="${EXT_APP2_PORT:-8555}"    # static PAT 8555 -> server 5555

SSH=(ssh -i "$KEY" -p "$SSH_PORT" -o BatchMode=yes -o StrictHostKeyChecking=accept-new "$SSH_USER@$SERVER")

echo "== 1. Update uit GitHub en (her)start de apps op $SERVER"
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

# mappen + venvs + dependencies
bash "$FLASK_DIR/03_venv_deployment/prep_venv.sh"

# oude instanties stoppen (eerst via pid-bestand, daarna elke overgebleven Flask-app uit een venv)
for pf in "$FLASK_DIR"/run/app1.pid "$FLASK_DIR"/run/app2.pid; do
    [ -f "$pf" ] && kill "$(cat "$pf")" 2>/dev/null || true
    rm -f "$pf"
done
pkill -f 'venv/bin/python.*flask_app' 2>/dev/null || true
# een Docker-deployment gebruikt dezelfde poorten: stop die containers als ze bestaan
if command -v docker >/dev/null 2>&1; then
    sudo docker rm -f flask-app1 flask-app2 >/dev/null 2>&1 || true
fi
sleep 1

# beide apps starten in hun eigen venv, losgekoppeld van deze SSH-sessie
cd "$FLASK_DIR/01_flask_app"
setsid nohup ./venv/bin/python flask_app.py >"$FLASK_DIR/logs/app1.log" 2>&1 </dev/null &
echo $! >"$FLASK_DIR/run/app1.pid"

cd "$FLASK_DIR/02_flask_app_login"
./venv/bin/python seed.py >/dev/null
setsid nohup ./venv/bin/python flask_app_login.py >"$FLASK_DIR/logs/app2.log" 2>&1 </dev/null &
echo $! >"$FLASK_DIR/run/app2.pid"
sleep 4

# interne controle: op de server zelf
curl -s -m 20 -o /dev/null -w "   intern app1 http=%{http_code}\n" http://127.0.0.1:5050/
curl -sk -m 10 -o /dev/null -w "   intern app2 https=%{http_code}\n" https://127.0.0.1:5555/login
REMOTE

echo "== 2. Externe controle via de router (static PAT)"
curl -s -m 30 -o /dev/null -w "   extern app1 http=%{http_code} (http://$SERVER:$EXT_APP1_PORT/)\n" "http://$SERVER:$EXT_APP1_PORT/"
curl -sk -m 10 -o /dev/null -w "   extern app2 https=%{http_code} (https://$SERVER:$EXT_APP2_PORT/login)\n" "https://$SERVER:$EXT_APP2_PORT/login"
echo "deploy_venv.sh klaar"
