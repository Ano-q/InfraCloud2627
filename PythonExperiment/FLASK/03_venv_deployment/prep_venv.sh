#!/usr/bin/env bash
#prep_venv.sh ; bereidt een Linux-server voor op de venv-deployment van beide Flask-apps
# Draait OP DE SERVER (ubuntu-te). Veilig om opnieuw uit te voeren: enkel wat ontbreekt wordt aangemaakt.
set -euo pipefail

# de map FLASK/ staat een niveau boven deze scriptmap, waar de repo ook gekloond is
FLASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APPS=(01_flask_app 02_flask_app_login)

echo "[1/4] Mappen voor logs en proces-id's"
mkdir -p "$FLASK_DIR/logs" "$FLASK_DIR/run"

echo "[2/4] Systeemsoftware (python3 venv + pip)"
if ! python3 -c 'import ensurepip, venv' 2>/dev/null; then
    echo "      python3-venv ontbreekt -> installeren met apt"
    sudo apt-get update -qq
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq python3-venv python3-pip
else
    echo "      al aanwezig ($(python3 --version))"
fi

echo "[3/4] Eén virtual environment per app"
for app in "${APPS[@]}"; do
    if [ ! -d "$FLASK_DIR/$app/venv" ]; then
        python3 -m venv "$FLASK_DIR/$app/venv"
        echo "      $app/venv aangemaakt"
    else
        echo "      $app/venv bestaat al"
    fi
done

echo "[4/4] Dependencies uit requirements.txt"
for app in "${APPS[@]}"; do
    "$FLASK_DIR/$app/venv/bin/pip" install --quiet --disable-pip-version-check \
        -r "$FLASK_DIR/$app/requirements.txt"
    echo "      $app: $("$FLASK_DIR/$app/venv/bin/pip" list --format=freeze 2>/dev/null | grep -iE '^(flask|requests|cryptography)==' | tr '\n' ' ')"
done

echo "prep_venv.sh klaar"
