#!/usr/bin/env bash
set -euo pipefail

PROFILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      PROFILE="${2:-}"
      shift 2
      ;;
    --profile=*)
      PROFILE="${1#*=}"
      shift
      ;;
    *)
      echo "Usage: ./scripts/verify_workstation.sh [--profile dell|lab1]" >&2
      exit 1
      ;;
  esac
done

if [[ -z "${PROFILE}" ]]; then
  case "$(hostname)" in
    dell)   PROFILE="dell" ;;
    ezqdav) PROFILE="lab1" ;;
    *)      PROFILE="generic" ;;
  esac
fi

GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
BLUE="\033[1;34m"
NC="\033[0m"

ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail()  { echo -e "${RED}[FAIL]${NC} $*"; FAILED=1; }
info()  { echo -e "${BLUE}==>${NC} $*"; }

has() { command -v "$1" >/dev/null 2>&1; }

FAILED=0

info "Workstation verification (Ubuntu 26.04 LTS | profile=${PROFILE}) - $(date)"
echo

info "OS / Kernel / Rust core"
if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "  OS: ${PRETTY_NAME:-unknown}"
  if [[ "${VERSION_ID:-}" == "26.04" ]]; then
    ok "Running target Ubuntu 26.04 LTS"
  else
    warn "Expected Ubuntu 26.04 LTS, detected ${VERSION_ID:-unknown}"
  fi
else
  warn "Could not read /etc/os-release"
fi
echo "  Kernel: $(uname -r)"
if has sudo && sudo --version 2>/dev/null | grep -qi "sudo-rs"; then
  ok "sudo-rs active: $(sudo --version | head -n 1)"
fi
if ls --version 2>/dev/null | grep -qi "uutils"; then
  ok "uutils coreutils active: $(ls --version | head -n 1)"
fi
echo

info "Device registry"
if [[ -f "devices.yaml" ]]; then
  ok "devices.yaml present"
else
  warn "devices.yaml missing in current directory"
fi
echo

info "PATH sanity"
if echo "$PATH" | tr ':' '\n' | grep -qx "$HOME/.local/bin"; then
  ok "$HOME/.local/bin in PATH"
else
  warn "$HOME/.local/bin not in PATH (recommended). Add to $HOME/.profile or $HOME/.bashrc"
fi
echo

info "Shell / Rust CLI / direnv"
if has tmux; then ok "tmux present"; else warn "tmux missing (run shell module)"; fi
if has rg; then ok "ripgrep (rg) present"; else warn "ripgrep missing"; fi
if has fd || has fdfind; then ok "fd present"; else warn "fd missing"; fi
if has bat || has batcat; then ok "bat present"; else warn "bat missing"; fi
if has direnv; then ok "direnv present"; else warn "direnv missing (base module installs it)"; fi
echo

info "Git / SSH"
if has git; then ok "git present"; else fail "git missing"; fi
if [[ -f "$HOME/.ssh/config" ]]; then
  if grep -q "Host lab1" "$HOME/.ssh/config"; then ok "SSH alias lab1 present"; else warn "SSH alias lab1 not found"; fi
  if grep -q "Host github.com-personal" "$HOME/.ssh/config"; then ok "SSH alias github.com-personal present"; else warn "SSH alias github.com-personal not found"; fi
else
  warn "$HOME/.ssh/config missing (git module creates it)"
fi
echo

info "Tailscale"
if has tailscale; then
  ok "tailscale present: $(tailscale version | head -n 1)"
  if tailscale status >/dev/null 2>&1; then
    ok "tailscale connected"
  else
    warn "tailscale installed but not connected (run: sudo tailscale up)"
  fi
else
  warn "tailscale missing (run tailscale module)"
fi
echo

info "Google Antigravity"
if has antigravity; then ok "antigravity IDE present"; else warn "antigravity IDE missing"; fi
if has agy; then ok "agy CLI present: $(agy --version 2>/dev/null | head -n 1)"; else warn "agy CLI missing"; fi
if [[ -f /etc/sysctl.d/99-antigravity-dev.conf ]]; then
  ok "inotify tuning present (/etc/sysctl.d/99-antigravity-dev.conf)"
else
  warn "inotify tuning missing"
fi
echo

info "Python / Node toolchains"
if has pyenv; then ok "pyenv present"; else warn "pyenv missing (python module)"; fi
if has poetry; then ok "poetry present"; else warn "poetry missing (python module uses pipx)"; fi
if [[ -d "$HOME/.nvm" ]]; then
  ok "$HOME/.nvm exists"
else
  warn "$HOME/.nvm missing (node module)"
fi
echo

if [[ "${PROFILE}" == "lab1" ]]; then
  info "Docker / NVIDIA GPU (lab1)"
  if has docker; then
    ok "docker present: $(docker --version | sed 's/,.*//')"
    if docker ps >/dev/null 2>&1; then ok "docker reachable without sudo"; else warn "docker requires sudo or re-login"; fi
  else
    fail "docker missing on lab1"
  fi
  if has nvidia-smi; then
    ok "nvidia-smi present: $(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader | head -n 1)"
  else
    fail "nvidia-smi missing on lab1"
  fi
  if has sunshine; then
    ok "sunshine present: $(command -v sunshine)"
    if systemctl --user is-active app-dev.lizardbyte.app.Sunshine.service >/dev/null 2>&1; then
      ok "Sunshine user service ACTIVE"
    else
      warn "Sunshine user service not ACTIVE"
    fi
  else
    warn "sunshine missing (run sunshine module)"
  fi
  if has gsettings; then
    IDLE_DELAY="$(gsettings get org.gnome.desktop.session idle-delay 2>/dev/null || echo '')"
    if [[ "${IDLE_DELAY}" == "uint32 0" ]]; then
      ok "GNOME idle-delay disabled (DRM KMS capture safe)"
    else
      warn "GNOME idle-delay is '${IDLE_DELAY}' (recommend 0 for Sunshine)"
    fi
  fi
  echo
fi

if [[ "${PROFILE}" == "dell" ]]; then
  info "Desktop GNOME 50 / Font / Vulkan (dell)"
  if fc-list : family | grep -Fqx "PlemolJP Console NF"; then
    ok "PlemolJP Console NF font installed"
  else
    warn "PlemolJP Console NF font missing"
  fi
  if has gnome-extensions; then
    for ext in unite@hardpixel.eu blur-my-shell@aunetx just-perfection-desktop@just-perfection tiling-assistant@ubuntu.com; do
      if gnome-extensions info "${ext}" 2>/dev/null | grep -q "State: ACTIVE"; then
        ok "Extension ACTIVE: ${ext}"
      else
        warn "Extension not ACTIVE: ${ext}"
      fi
    done
  fi
  if has powerprofilesctl; then
    PWR_PROFILE="$(powerprofilesctl get 2>/dev/null || echo 'unknown')"
    if [[ "${PWR_PROFILE}" == "balanced" ]]; then
      ok "Power profile: balanced"
    else
      warn "Power profile is '${PWR_PROFILE}' (recommend: balanced)"
    fi
  fi
  if [[ -f "$HOME/.config/environment.d/90-wayland-intel-gpu.conf" ]]; then
    ok "Wayland/Intel VA-API environment.d config present"
  else
    warn "Missing ~/.config/environment.d/90-wayland-intel-gpu.conf"
  fi
  if [[ "${LIBVA_DRIVER_NAME:-}" == "iHD" && "${ELECTRON_OZONE_PLATFORM_HINT:-}" == "auto" ]]; then
    ok "Session env active (LIBVA_DRIVER_NAME=iHD, ELECTRON_OZONE_PLATFORM_HINT=auto)"
  else
    warn "Session env not loaded yet (re-login required)"
  fi
  if grep -q "AcceleratedVideoDecodeLinuxGL" "$HOME/.local/share/applications/brave-origin.desktop" 2>/dev/null; then
    ok "Brave Origin local .desktop VA-API override present"
  else
    warn "Brave Origin local .desktop override missing"
  fi
  if mountpoint -q /media/ezqdavid-zq && [[ -L "$HOME/storage" ]]; then
    ok "Secondary storage mounted (/media/ezqdavid-zq -> ~/storage)"
  else
    warn "Secondary storage not mounted or ~/storage symlink missing"
  fi
  if has vulkaninfo && vulkaninfo --summary 2>/dev/null | grep -qi "intel"; then
    ok "Intel Vulkan driver detected"
  else
    warn "Intel Vulkan driver not detected"
  fi
  echo
fi

info "Gaming (Steam)"
if dpkg-query -W -f='${Status}' steam-launcher 2>/dev/null | grep -q "install ok installed"; then
  ok "steam-launcher (.deb) installed"
else
  warn "steam-launcher not installed"
fi
echo

info "Secrets / Hardening"
if has age; then ok "age present"; else warn "age missing"; fi
if has sops; then ok "sops present"; else warn "sops missing"; fi
if has gitleaks; then ok "gitleaks present"; else warn "gitleaks missing"; fi
if has ufw; then ok "ufw present"; else warn "ufw missing"; fi
echo

info "Summary"
if [[ "${FAILED}" -eq 0 ]]; then
  ok "All critical checks passed for profile '${PROFILE}' (warnings may remain)."
else
  fail "Some critical checks failed for profile '${PROFILE}'."
fi
exit "${FAILED}"
