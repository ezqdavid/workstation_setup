#!/usr/bin/env bash
set -euo pipefail

# Ubuntu 26.04 LTS / GNOME 50 desktop module (Wayland-first, macOS-style top bar via Unite)
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
  fontconfig unzip jq curl ca-certificates \
  gnome-shell-extension-manager gnome-tweaks

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# --- 1) PlemolJP Console NF font (dynamic latest release) ---
PLEMOL_URL="$(
  curl -fsSL "https://api.github.com/repos/yuru7/PlemolJP/releases/latest" \
    | jq -r '.assets[] | select(.name | test("^PlemolJP_NF_.*\\.zip$")) | .browser_download_url' \
    | head -n 1
)"
if [[ -n "${PLEMOL_URL}" && "${PLEMOL_URL}" != "null" ]]; then
  curl -fsSL -o "${TMP_DIR}/plemoljp_nf.zip" "${PLEMOL_URL}"
  mkdir -p "${TMP_DIR}/plemoljp" "${HOME}/.local/share/fonts/PlemolJP_NF"
  unzip -qo "${TMP_DIR}/plemoljp_nf.zip" -d "${TMP_DIR}/plemoljp"
  find "${TMP_DIR}/plemoljp" -type f -iname '*.ttf' -exec cp -f {} "${HOME}/.local/share/fonts/PlemolJP_NF/" \;
  fc-cache -fv >/dev/null
  echo "PlemolJP Console NF installed."
fi

# --- 2) Install GNOME 50 extensions ---
install_ego_ext() {
  local uuid="$1"
  local dl_path
  dl_path="$(
    curl -fsSL -A "gnome-shell/50.1" \
      "https://extensions.gnome.org/extension-info/?uuid=${uuid}&shell_version=50" \
      | jq -r '.download_url // empty'
  )"
  if [[ -n "${dl_path}" ]]; then
    curl -fsSL -A "gnome-shell/50.1" -o "${TMP_DIR}/${uuid}.zip" "https://extensions.gnome.org${dl_path}"
    gnome-extensions install --force "${TMP_DIR}/${uuid}.zip"
    echo "Installed extension: ${uuid}"
  else
    echo "Warning: could not resolve GNOME 50 build for ${uuid}"
  fi
}

if command -v gnome-extensions >/dev/null 2>&1; then
  # Unite from GitHub Releases (supports GNOME 45-51 and pure Wayland)
  UNITE_URL="$(
    curl -fsSL "https://api.github.com/repos/hardpixel/unite-shell/releases/latest" \
      | jq -r '.assets[] | select(.name | test("^unite-v.*\\.zip$")) | .browser_download_url' \
      | head -n 1
  )"
  if [[ -n "${UNITE_URL}" && "${UNITE_URL}" != "null" ]]; then
    curl -fsSL -o "${TMP_DIR}/unite.zip" "${UNITE_URL}"
    rm -rf "${HOME}/.local/share/gnome-shell/extensions/unite@hardpixel.eu"
    gnome-extensions install --force "${TMP_DIR}/unite.zip"
    echo "Installed extension: unite@hardpixel.eu"
  fi

  install_ego_ext "blur-my-shell@aunetx"
  install_ego_ext "just-perfection-desktop@just-perfection"
fi

# --- 3) Apply GNOME desktop & extension settings ---
gsettings set org.gnome.shell disable-user-extensions false
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface monospace-font-name 'PlemolJP Console NF 11'

# Default terminal: Ptyxis (native Ubuntu 26.04 / GNOME 50 terminal)
if gsettings list-schemas | grep -qx "org.gnome.Ptyxis"; then
  gsettings set org.gnome.Ptyxis interface-style 'dark'
  gsettings set org.gnome.Ptyxis use-system-font true
  gsettings set org.gnome.Ptyxis font-name 'PlemolJP Console NF 11'
  gsettings set org.gnome.Ptyxis audible-bell false
  gsettings set org.gnome.Ptyxis restore-session true
  mkdir -p "${HOME}/.config"
  printf '%s\n' "org.gnome.Ptyxis.desktop" > "${HOME}/.config/xdg-terminals.list"
fi

# Unite: always hide titlebars and integrate window buttons/title into top bar
UNITE_SCHEMA="${HOME}/.local/share/gnome-shell/extensions/unite@hardpixel.eu/schemas"
if [[ -d "${UNITE_SCHEMA}" ]]; then
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite hide-window-titlebars 'always'
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite show-window-buttons 'both'
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite show-window-title 'both'
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite enable-titlebar-actions true
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite show-appmenu-button true
  gsettings --schemadir "${UNITE_SCHEMA}" set org.gnome.shell.extensions.unite extend-left-box true
fi

# Blur My Shell: glass panel/overview/dock, applications blur OFF for smooth Intel UHD FPS
BMS_SCHEMA="${HOME}/.local/share/gnome-shell/extensions/blur-my-shell@aunetx/schemas"
if [[ -d "${BMS_SCHEMA}" ]]; then
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.overview blur true
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.panel blur true
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.panel sigma 28
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.panel brightness 0.65
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.dash-to-dock blur true
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.dash-to-dock sigma 28
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.dash-to-dock brightness 0.65
  gsettings --schemadir "${BMS_SCHEMA}" set org.gnome.shell.extensions.blur-my-shell.applications blur false
fi

# Just Perfection: minimal top bar + fast animations
JP_SCHEMA="${HOME}/.local/share/gnome-shell/extensions/just-perfection-desktop@just-perfection/schemas"
if [[ -d "${JP_SCHEMA}" ]]; then
  gsettings --schemadir "${JP_SCHEMA}" set org.gnome.shell.extensions.just-perfection activities-button false
  gsettings --schemadir "${JP_SCHEMA}" set org.gnome.shell.extensions.just-perfection accessibility-menu false
  gsettings --schemadir "${JP_SCHEMA}" set org.gnome.shell.extensions.just-perfection animation 3
fi

# Ensure standard Super + arrow tiling shortcuts are intact
gsettings reset org.gnome.mutter.keybindings toggle-tiled-left || true
gsettings reset org.gnome.mutter.keybindings toggle-tiled-right || true
if gsettings list-schemas | grep -qx "org.gnome.shell.extensions.tiling-assistant"; then
  for key in tile-left-half tile-right-half tile-maximize restore-window; do
    gsettings reset org.gnome.shell.extensions.tiling-assistant "${key}" || true
  done
fi

# Enable extensions in gsettings (loads live or on next login under Wayland)
python3 - <<'PY'
import ast, subprocess
raw = subprocess.check_output(["gsettings", "get", "org.gnome.shell", "enabled-extensions"], text=True).strip()
current = [] if raw.startswith("@as") else ast.literal_eval(raw)
for ext in ["unite@hardpixel.eu", "blur-my-shell@aunetx", "just-perfection-desktop@just-perfection"]:
    if ext not in current:
        current.append(ext)
val = "[" + ", ".join(f"'{e}'" for e in current) + "]"
subprocess.check_call(["gsettings", "set", "org.gnome.shell", "enabled-extensions", val])
PY


# --- 4) System-wide Wayland & Intel VA-API defaults ---
mkdir -p "${HOME}/.config/environment.d"
cat << 'ENVEOF' > "${HOME}/.config/environment.d/90-wayland-intel-gpu.conf"
# Force Electron apps (VS Code, Discord, Antigravity, etc.) to use native Wayland
ELECTRON_OZONE_PLATFORM_HINT=auto

# Force Intel Gen8+ VA-API hardware video driver (iHD) over legacy i965
LIBVA_DRIVER_NAME=iHD

# Ensure Firefox/Gecko apps run native Wayland
MOZ_ENABLE_WAYLAND=1
ENVEOF

# --- 5) Brave Origin local .desktop overrides (Wayland + Intel VA-API, no Vulkan) ---
BRAVE_FLAGS="--ozone-platform-hint=auto --enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL --disable-features=Vulkan --ignore-gpu-blocklist"
mkdir -p "${HOME}/.local/share/applications"
for src in /usr/share/applications/brave-origin.desktop /usr/share/applications/com.brave.Origin.desktop; do
  if [[ -f "${src}" ]]; then
    dst="${HOME}/.local/share/applications/$(basename "${src}")"
    cp "${src}" "${dst}"
    sed -i -E "s|^(Exec=[^ ]+)|\1 ${BRAVE_FLAGS}|g" "${dst}"
  fi
done
update-desktop-database "${HOME}/.local/share/applications" 2>/dev/null || true

# --- 6) Thermal stability: default to balanced power profile ---
if command -v powerprofilesctl >/dev/null 2>&1; then
  powerprofilesctl set balanced || true
fi


# --- 7) Lean home directory structure, XDG user-dirs & Nautilus bookmarks ---
mkdir -p "${HOME}/inbox" "${HOME}/projects" "${HOME}/docs" "${HOME}/media"

cat << 'XDGEOF' > "${HOME}/.config/user-dirs.dirs"
XDG_DESKTOP_DIR="$HOME"
XDG_DOWNLOAD_DIR="$HOME/inbox"
XDG_TEMPLATES_DIR="$HOME"
XDG_PUBLICSHARE_DIR="$HOME"
XDG_DOCUMENTS_DIR="$HOME/docs"
XDG_MUSIC_DIR="$HOME/media"
XDG_PICTURES_DIR="$HOME/media"
XDG_VIDEOS_DIR="$HOME/media"
XDGEOF

mkdir -p "${HOME}/.config/gtk-3.0"
cat << BOOKMARKS > "${HOME}/.config/gtk-3.0/bookmarks"
file://${HOME}/inbox Inbox
file://${HOME}/projects Projects
file://${HOME}/docs Docs
file://${HOME}/media Media
file://${HOME}/storage Storage
BOOKMARKS

echo "GNOME desktop module complete (log out/in if extensions were newly installed)."
