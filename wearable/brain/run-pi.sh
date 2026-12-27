#!/usr/bin/env bash
# Start Jarvis Brain on a Raspberry Pi. The watch on Wi-Fi must be able to reach it.
set -euo pipefail

cd "$(dirname "$0")"

if [ ! -x .venv/bin/python ]; then
  echo "Run bash setup-pi.sh first. It installs Python packages for Jarvis."
  exit 1
fi

if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created .env from the example file. Jarvis will start in practice mode until you add an API key."
fi

port="8787"
if [ -f .env ]; then
  parsed="$(grep -E '^JARVIS_PORT=' .env | tail -n 1 | cut -d= -f2- | tr -d '[:space:]' || true)"
  if [ -n "${parsed}" ]; then
    port="${parsed}"
  fi
fi

lan_ip=""
if command -v hostname >/dev/null 2>&1; then
  lan_ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
fi
if [ -z "${lan_ip}" ] && command -v ip >/dev/null 2>&1; then
  lan_ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}')"
fi

echo ""
echo "Starting Jarvis Brain. Leave this window open while you test."
echo "  On this Pi:              http://127.0.0.1:${port}"
if [ -n "${lan_ip}" ] && [ "${lan_ip}" != "127.0.0.1" ]; then
  echo "  Type this into the watch: http://${lan_ip}:${port}"
else
  echo "  Could not find the Pi's Wi-Fi address. Run: hostname -I"
  echo "  Then type http://THAT-ADDRESS:${port} into the watch."
fi
echo "Ctrl+C stops Jarvis."
echo ""

# Bind on every network address so the watch can connect over Wi-Fi.
export JARVIS_HOST=0.0.0.0
export JARVIS_PORT="${port}"
exec .venv/bin/python -m jarvis_brain
