#!/usr/bin/env bash
#prep_docker.sh ; bereidt een Linux-server voor op de Docker-deployment van beide Flask-apps
# Draait OP DE SERVER (ubuntu-te). Veilig om opnieuw uit te voeren: enkel wat ontbreekt wordt geïnstalleerd of gestart.
set -euo pipefail

FLASK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[1/4] Mappen"
mkdir -p "$FLASK_DIR/logs" "$FLASK_DIR/run"

echo "[2/4] Docker Engine"
if ! command -v docker >/dev/null 2>&1; then
    echo "      docker ontbreekt -> docker.io installeren met apt"
    sudo apt-get -o Acquire::ForceIPv4=true update -qq
    sudo DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::ForceIPv4=true install -y -qq docker.io
else
    echo "      al aanwezig ($(sudo docker --version))"
fi

echo "[3/4] Docker-service: activeren bij opstarten en starten"
sudo systemctl enable --now docker >/dev/null 2>&1
if [ "$(systemctl is-active docker)" != "active" ]; then
    echo "      FOUT: de docker-service is niet actief" >&2
    exit 1
fi
echo "      service: $(systemctl is-active docker), bij opstarten: $(systemctl is-enabled docker)"

echo "[4/4] Controle: Docker antwoordt en er is schijfruimte voor images"
sudo docker info --format '      opslagmap: {{.DockerRootDir}}  driver: {{.Driver}}'
root_dir="$(sudo docker info --format '{{.DockerRootDir}}')"
vrij_mb="$(df -Pm "$root_dir" | awk 'NR==2{print $4}')"
echo "      vrije ruimte voor images: ${vrij_mb} MB"
if [ "$vrij_mb" -lt 800 ]; then
    echo "      WAARSCHUWING: minder dan 800 MB vrij; het bouwen van images kan mislukken" >&2
fi

echo "prep_docker.sh klaar"
