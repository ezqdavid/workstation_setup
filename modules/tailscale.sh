#!/usr/bin/env bash
set -euo pipefail

if ! command -v tailscale >/dev/null 2>&1; then
  echo "Installing Tailscale..."
  curl -fsSL https://tailscale.com/install.sh | sh
else
  echo "Tailscale already installed: $(tailscale version | head -n 1)"
fi

sudo systemctl enable --now tailscaled

if tailscale status >/dev/null 2>&1; then
  echo "Tailscale is connected."
else
  cat <<'EOT'
Tailscale daemon is running. Connect this device with:
  sudo tailscale up
For SSH access via Tailscale on servers (e.g. lab1):
  sudo tailscale up --ssh
EOT
fi
