#!/usr/bin/env bash
set -euo pipefail

if ! dpkg --print-foreign-architectures | grep -qx "i386"; then
  sudo dpkg --add-architecture i386
  sudo apt-get update -y
fi

sudo apt-get install -y --no-install-recommends \
  vulkan-tools \
  mesa-vulkan-drivers \
  mesa-vulkan-drivers:i386 \
  libgl1-mesa-dri:i386 \
  libglx-mesa0:i386

if dpkg-query -W -f='${Status}' steam-launcher 2>/dev/null | grep -q "install ok installed"; then
  echo "Steam (steam-launcher .deb) is already installed."
else
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  curl -fsSL -o "${TMP_DIR}/steam.deb" "https://cdn.fastly.steamstatic.com/client/installer/steam.deb"
  sudo apt-get install -y "${TMP_DIR}/steam.deb"
  echo "Steam native (.deb) installed."
fi
