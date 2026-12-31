#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/workday_inventory.sh [--output <file>]

Creates a local, read-only inventory of installed packages, running processes
and services, plus a short check of common work tools.
Default output: ~/.local/state/workstation-setup/inventory/
USAGE
}

OUTPUT_FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --output)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "--output requires a file path" >&2
        exit 2
      fi
      OUTPUT_FILE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$OUTPUT_FILE" ]]; then
  STATE_DIR="${XDG_STATE_HOME:-"$HOME/.local/state"}"
  OUTPUT_DIR="$STATE_DIR/workstation-setup/inventory"
  mkdir -p "$OUTPUT_DIR"
  OUTPUT_FILE="$OUTPUT_DIR/inventory-$(date +%F-%H%M%S).txt"
else
  OUTPUT_DIR="$(dirname "$OUTPUT_FILE")"
  mkdir -p "$OUTPUT_DIR"
fi

has() {
  command -v "$1" >/dev/null 2>&1
}

umask 077
{
  printf 'Workstation inventory\n'
  printf 'Generated: %s\n' "$(date --iso-8601=seconds)"
  printf 'Host: %s\n' "$(hostname)"
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    printf 'OS: %s\n' "${PRETTY_NAME:-unknown}"
  fi

  printf '\n=== Work readiness ===\n'
  for tool in git python3; do
    if has "$tool"; then
      printf '[OK]       %-12s %s\n' "$tool" "$(command -v "$tool")"
    else
      printf '[MISSING]  %s (core work tool)\n' "$tool"
    fi
  done
  for tool in curl node npm gh; do
    if has "$tool"; then
      printf '[AVAILABLE] %-12s %s\n' "$tool" "$(command -v "$tool")"
    else
      printf '[OPTIONAL]  %s not installed\n' "$tool"
    fi
  done

  printf '\n=== Storage and memory ===\n'
  df -h "$HOME"
  if has free; then
    free -h
  else
    printf '[INFO] free command unavailable\n'
  fi

  printf '\n=== Installed APT packages ===\n'
  if has dpkg-query; then
    dpkg-query -W -f='${db:Status-Abbrev}\t${binary:Package}\t${Version}\n' |
      awk -F '\t' '$1 ~ /^ii/ { print $2 "\t" $3 }' |
      sort
  else
    printf '[INFO] dpkg-query unavailable\n'
  fi

  printf '\n=== Installed Flatpak apps ===\n'
  if has flatpak; then
    if ! flatpak list --app --columns=application,name,version,branch,origin; then
      printf '[WARN] Could not list Flatpak apps\n'
    fi
  else
    printf '[INFO] Flatpak not installed\n'
  fi

  printf '\n=== Installed Snap packages ===\n'
  if has snap; then
    if ! snap list; then
      printf '[WARN] Could not list Snap packages\n'
    fi
  else
    printf '[INFO] Snap not installed\n'
  fi

  printf '\n=== Running processes (no command-line arguments) ===\n'
  ps -eo pid,ppid,stat,%cpu,%mem,etime,comm --sort=-%cpu

  printf '\n=== Running system services ===\n'
  if has systemctl; then
    if ! systemctl list-units --type=service --state=running --no-legend --no-pager; then
      printf '[WARN] Could not list system services\n'
    fi

    printf '\n=== Running user services ===\n'
    if ! systemctl --user list-units --type=service --state=running --no-legend --no-pager; then
      printf '[INFO] User systemd services unavailable in this session\n'
    fi
  else
    printf '[INFO] systemctl unavailable\n'
  fi
} > "$OUTPUT_FILE"

printf 'Inventory saved to: %s\n' "$OUTPUT_FILE"
printf 'The script only reads system state and writes this report.\n'
