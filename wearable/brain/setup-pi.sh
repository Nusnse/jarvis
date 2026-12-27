#!/usr/bin/env bash
# Install Jarvis Brain on Raspberry Pi OS (Debian, Bookworm, or Trixie).
# Safe to run more than once. It does not overwrite an existing .env file.
set -euo pipefail

cd "$(dirname "$0")"

say() {
  printf '%s\n' "$*"
}

need_python_hint() {
  say ""
  say "Python 3 is missing, or its virtual-environment tools are missing."
  say "On the Raspberry Pi, run this, then run bash setup-pi.sh again:"
  say ""
  say "  sudo apt install -y python3-venv"
  say ""
}

python_ready() {
  command -v python3 >/dev/null 2>&1 || return 1
  python3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)" >/dev/null 2>&1 || return 1
  python3 -c "import ensurepip, venv" >/dev/null 2>&1 || return 1
}

install_python_tools() {
  if ! command -v apt-get >/dev/null 2>&1; then
    return 1
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    return 1
  fi
  # Only install without asking if sudo can run with no password prompt.
  if ! sudo -n true >/dev/null 2>&1; then
    return 1
  fi
  say "Python's virtual-environment tools are missing. Installing them now..."
  sudo -n apt-get update
  sudo -n apt-get install -y python3 python3-venv
}

say "Installing Jarvis Brain on this Raspberry Pi..."

if ! python_ready; then
  if ! install_python_tools || ! python_ready; then
    need_python_hint
    exit 1
  fi
fi

if [ ! -x .venv/bin/python ]; then
  say "Creating a private Python folder (.venv)..."
  rm -rf .venv
  if ! python3 -m venv .venv; then
    need_python_hint
    exit 1
  fi
fi

say "Installing the Python packages Jarvis needs..."
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt

if [ ! -f .env ]; then
  cp .env.example .env
  say "Created .env from the example file. The API key line is still empty, so Jarvis will start in practice mode."
else
  say ".env is already here. Leaving it unchanged."
fi

say ""
say "Jarvis Brain is installed."
say ""
say "Next steps:"
say "  1. Start it for a first test:     bash run-pi.sh"
say "  2. Open the address it prints in a browser and send a sentence."
say "     Practice mode is enough to prove the page and the reply path work."
say "  3. When you have an API key, open .env (for example: nano .env),"
say "     put the key on the LLM_API_KEY= line, save, and start Jarvis again."
say "  4. To keep Jarvis running after a reboot:  bash install-service.sh"
say ""
say "Leave the run-pi.sh window open while you test. Ctrl+C stops it."
