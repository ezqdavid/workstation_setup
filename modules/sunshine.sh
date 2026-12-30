#!/usr/bin/env bash
set -euo pipefail

# Sunshine streaming host setup for Ubuntu 26.04 LTS (intended for lab1 / NVIDIA NVENC)
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends curl jq ca-certificates libcap2-bin

# Ensure input/video groups and systemd lingering so Sunshine stays up headless
sudo usermod -aG input,video "$USER" 2>/dev/null || true
sudo loginctl enable-linger "$USER" 2>/dev/null || true

# Install Sunshine (.deb) if missing
if ! command -v sunshine >/dev/null 2>&1; then
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  SUNSHINE_URL="$(
    curl -fsSL "https://api.github.com/repos/LizardByte/Sunshine/releases/latest" \
      | jq -r '([.assets[] | select(.name | test("sunshine-ubuntu-26\\.04-amd64\\.deb$")) | .browser_download_url] + [.assets[] | select(.name | test("sunshine-ubuntu-.*-amd64\\.deb$")) | .browser_download_url]) | first // empty'
  )"
  if [[ -z "${SUNSHINE_URL}" ]]; then
    echo "Error: could not find Sunshine Ubuntu .deb asset in latest release." >&2
    exit 1
  fi
  echo "Downloading Sunshine from: ${SUNSHINE_URL}"
  curl -fsSL -o "${TMP_DIR}/sunshine.deb" "${SUNSHINE_URL}"
  sudo apt-get install -y "${TMP_DIR}/sunshine.deb"
else
  echo "Sunshine already installed: $(command -v sunshine)"
fi

# Ensure DRM/KMS and nice capabilities for smooth capture
SUNSHINE_BIN="$(command -v sunshine)"
sudo setcap cap_sys_admin,cap_sys_nice+p "${SUNSHINE_BIN}"

# Seed NVENC/HEVC/AV1 defaults without overwriting an existing config
SUNSHINE_CONF_DIR="${HOME}/.config/sunshine"
SUNSHINE_CONF="${SUNSHINE_CONF_DIR}/sunshine.conf"
mkdir -p "${SUNSHINE_CONF_DIR}"
if [[ ! -f "${SUNSHINE_CONF}" ]]; then
  cat <<'EOT' > "${SUNSHINE_CONF}"
encoder = nvenc
hevc_mode = 2
av1_mode = 2
nvenc_preset = 1
nvenc_twopass = quarter_res
nvenc_spatial_aq = enabled
EOT
  echo "Created default ${SUNSHINE_CONF}"
fi

# Enable systemd user service
if systemctl --user list-unit-files app-dev.lizardbyte.app.Sunshine.service >/dev/null 2>&1; then
  systemctl --user enable app-dev.lizardbyte.app.Sunshine.service || true
fi

# Allow Sunshine/Moonlight ports if ufw is active
if command -v ufw >/dev/null 2>&1 && sudo ufw status | grep -qi "Status: active"; then
  sudo ufw allow 47984,47989,47990,48010/tcp comment "Sunshine TCP" >/dev/null
  sudo ufw allow 47998:48000/udp comment "Sunshine UDP stream" >/dev/null
  sudo ufw allow 48002,48010/udp comment "Sunshine UDP control" >/dev/null
fi

# Prevent GNOME idle/DPMS blanking that stalls KMS framebuffer capture
if command -v gsettings >/dev/null 2>&1; then
  export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"
  gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing' || true
  gsettings set org.gnome.desktop.session idle-delay 0 || true
  gsettings set org.gnome.desktop.screensaver lock-enabled false || true
fi

echo "Sunshine module complete."
