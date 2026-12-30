#!/usr/bin/env bash
set -euo pipefail

# Parse optional --profile <name> flag
PROFILE_ARG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      PROFILE_ARG="${2:-}"
      shift 2
      ;;
    --profile=*)
      PROFILE_ARG="${1#*=}"
      shift
      ;;
    -h|--help)
      echo "Usage: ./bootstrap.sh [--profile dell|lab1]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -n "${PROFILE_ARG}" ]]; then
  PROFILE_FILE="profiles/${PROFILE_ARG}.env"
  if [[ ! -f "${PROFILE_FILE}" ]]; then
    echo "Profile not found: ${PROFILE_FILE}" >&2
    exit 1
  fi
  # shellcheck disable=SC1090
  source "${PROFILE_FILE}"
fi

DEV_ROOT="${DEV_ROOT:-$HOME/dev}"
INSTALL_BASE="${INSTALL_BASE:-1}"
INSTALL_SHELL="${INSTALL_SHELL:-1}"
INSTALL_DOTFILES="${INSTALL_DOTFILES:-1}"
INSTALL_GIT="${INSTALL_GIT:-1}"
INSTALL_PYTHON="${INSTALL_PYTHON:-1}"
INSTALL_NODE="${INSTALL_NODE:-1}"
INSTALL_DOCKER="${INSTALL_DOCKER:-1}"
INSTALL_GPU="${INSTALL_GPU:-1}"
INSTALL_SECRETS="${INSTALL_SECRETS:-1}"
INSTALL_BACKUP="${INSTALL_BACKUP:-1}"
INSTALL_MONITORING="${INSTALL_MONITORING:-1}"
INSTALL_HARDENING="${INSTALL_HARDENING:-1}"
INSTALL_TAILSCALE="${INSTALL_TAILSCALE:-1}"
INSTALL_ANTIGRAVITY="${INSTALL_ANTIGRAVITY:-1}"
INSTALL_DESKTOP_GNOME="${INSTALL_DESKTOP_GNOME:-0}"
INSTALL_GAMING="${INSTALL_GAMING:-0}"
INSTALL_SUNSHINE="${INSTALL_SUNSHINE:-0}"

log() { printf "\n\033[1;34m==>\033[0m %s\n" "$*"; }
run_module() { log "Running module: $1"; bash "modules/$1.sh"; }

if [[ -n "${PROFILE_ARG}" ]]; then
  log "Bootstrapping Ubuntu 26.04 LTS with profile: ${PROFILE_ARG}"
else
  log "Bootstrapping Ubuntu 26.04 LTS (default module flags)"
fi

mkdir -p "$DEV_ROOT"/{repos,sandbox,notes,scripts,tmp}

[[ "$INSTALL_BASE" == "1" ]]          && run_module base
[[ "$INSTALL_SHELL" == "1" ]]         && run_module shell
[[ "$INSTALL_GIT" == "1" ]]           && run_module git
[[ "$INSTALL_DOTFILES" == "1" ]]      && run_module dotfiles
[[ "$INSTALL_PYTHON" == "1" ]]        && run_module python
[[ "$INSTALL_NODE" == "1" ]]          && run_module node
[[ "$INSTALL_DOCKER" == "1" ]]        && run_module docker
[[ "$INSTALL_GPU" == "1" ]]           && run_module gpu
[[ "$INSTALL_SECRETS" == "1" ]]       && run_module secrets
[[ "$INSTALL_HARDENING" == "1" ]]     && run_module hardening
[[ "$INSTALL_BACKUP" == "1" ]]        && run_module backup
[[ "$INSTALL_MONITORING" == "1" ]]    && run_module monitoring
[[ "$INSTALL_TAILSCALE" == "1" ]]     && run_module tailscale
[[ "$INSTALL_ANTIGRAVITY" == "1" ]]   && run_module antigravity
[[ "$INSTALL_DESKTOP_GNOME" == "1" ]] && run_module desktop_gnome
[[ "$INSTALL_GAMING" == "1" ]]        && run_module gaming
[[ "$INSTALL_SUNSHINE" == "1" ]]      && run_module sunshine

log "Bootstrap complete."
echo "Next:"
echo "  - Open a new terminal (or: exec \$SHELL -l)"
echo "  - Log out/in if Docker group or GNOME extensions changed"
echo "  - Verify with: ./scripts/verify_workstation.sh${PROFILE_ARG:+ --profile ${PROFILE_ARG}}"
echo "  - Install hooks: ./scripts/install-dev-hooks.sh"
