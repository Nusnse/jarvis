#!/usr/bin/env bash
# Install a systemd service so Jarvis Brain starts on boot and restarts if it crashes.
# Safe to run more than once. It rewrites the service file to match this folder and user.
set -euo pipefail

cd "$(dirname "$0")"
BRAIN_DIR="$(pwd)"

if [ ! -x .venv/bin/python ]; then
  echo "Run bash setup-pi.sh first. It installs Python packages for Jarvis."
  exit 1
fi

if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created .env from the example file. Add your API key later, then restart the service."
fi

if ! command -v systemctl >/dev/null 2>&1 || [ ! -d /run/systemd/system ]; then
  echo "This script needs systemd. Raspberry Pi OS includes it."
  exit 1
fi

if [ "$(id -u)" -eq 0 ]; then
  SERVICE_USER="${SUDO_USER:-root}"
else
  SERVICE_USER="$(id -un)"
fi

if [ "${SERVICE_USER}" = "root" ]; then
  echo "Run this as your normal Pi user, not as root. Example: bash install-service.sh"
  exit 1
fi

SERVICE_GROUP="$(id -gn "${SERVICE_USER}")"
UNIT_PATH="/etc/systemd/system/jarvis-brain.service"
PYTHON_BIN="${BRAIN_DIR}/.venv/bin/python"

if ! command -v sudo >/dev/null 2>&1; then
  echo "This script needs sudo so it can install the startup service."
  exit 1
fi

echo "Installing the Jarvis Brain startup service..."
echo "  User:    ${SERVICE_USER}"
echo "  Folder:  ${BRAIN_DIR}"

sudo tee "${UNIT_PATH}" >/dev/null <<EOF
[Unit]
Description=Jarvis Brain
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=${SERVICE_USER}
Group=${SERVICE_GROUP}
WorkingDirectory=${BRAIN_DIR}
Environment=JARVIS_HOST=0.0.0.0
ExecStart=${PYTHON_BIN} -m jarvis_brain
Restart=on-failure
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable jarvis-brain.service
sudo systemctl restart jarvis-brain.service

port="8787"
parsed="$(grep -E '^JARVIS_PORT=' .env | tail -n 1 | cut -d= -f2- | tr -d '[:space:]' || true)"
if [ -n "${parsed}" ]; then
  port="${parsed}"
fi

lan_ip=""
if command -v hostname >/dev/null 2>&1; then
  lan_ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
fi

echo ""
echo "Jarvis Brain is set to start when the Pi boots, and to restart if it crashes."
if [ -n "${lan_ip}" ] && [ "${lan_ip}" != "127.0.0.1" ]; then
  echo "Type this into the watch: http://${lan_ip}:${port}"
fi
echo ""
echo "Useful commands:"
echo "  Check if it is running:   sudo systemctl status jarvis-brain"
echo "  Watch the log:            sudo journalctl -u jarvis-brain -f"
echo "  Restart after editing .env: sudo systemctl restart jarvis-brain"
echo "  Stop it:                  sudo systemctl stop jarvis-brain"
echo "  Start it again:           sudo systemctl start jarvis-brain"
echo ""
echo "Press Ctrl+C to leave the log view. That does not stop Jarvis."
