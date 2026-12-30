#!/usr/bin/env bash
set -euo pipefail

ANTIGRAVITY_HEADLESS="${ANTIGRAVITY_HEADLESS:-0}"

sudo apt-get update -y
sudo apt-get install -y --no-install-recommends ca-certificates curl gnupg jq

# --- Repository & IDE (skip GUI package when ANTIGRAVITY_HEADLESS=1) ---
if [[ "${ANTIGRAVITY_HEADLESS}" != "1" ]]; then
  sudo install -d -m 0755 /etc/apt/keyrings
  curl -fsSL https://us-central1-apt.pkg.dev/doc/repo-signing-key.gpg \
    | sudo gpg --dearmor --yes -o /etc/apt/keyrings/antigravity-repo-key.gpg
  sudo chmod 0644 /etc/apt/keyrings/antigravity-repo-key.gpg

  cat <<'EOT' | sudo tee /etc/apt/sources.list.d/antigravity.list >/dev/null
deb [signed-by=/etc/apt/keyrings/antigravity-repo-key.gpg] https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/ antigravity-debian main
EOT

  cat <<'EOT' | sudo tee /etc/apt/sources.list.d/antigravity-app.list >/dev/null
deb [signed-by=/etc/apt/keyrings/antigravity-repo-key.gpg] https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/ antigravity-app-debian main
EOT

  sudo apt-get update -y
  sudo apt-get install -y antigravity
fi

# --- Antigravity CLI (agy) ---
if curl -fsSL https://antigravity.google/cli/install.sh | bash; then
  echo "Antigravity CLI (agy) installed/updated."
elif command -v agy >/dev/null 2>&1; then
  echo "Warning: could not update agy, keeping existing $(command -v agy)."
else
  echo "Warning: failed to install agy CLI."
fi

# --- inotify limits for large projects ---
cat <<'EOT' | sudo tee /etc/sysctl.d/99-antigravity-dev.conf >/dev/null
fs.inotify.max_user_watches=524288
fs.inotify.max_user_instances=1024
EOT
sudo sysctl --system >/dev/null

# --- Merge IDE settings.json safely (non-headless) ---
if [[ "${ANTIGRAVITY_HEADLESS}" != "1" ]]; then
  AG_USER_DIR="${HOME}/.config/Antigravity/User"
  AG_SETTINGS="${AG_USER_DIR}/settings.json"
  mkdir -p "${AG_USER_DIR}"

  if [[ -f "${AG_SETTINGS}" ]]; then
    if [[ ! -f "${AG_SETTINGS}.bak" ]]; then
      cp -a "${AG_SETTINGS}" "${AG_SETTINGS}.bak"
    fi
  else
    printf '{}\n' > "${AG_SETTINGS}"
  fi

  TMP_SETTINGS="$(mktemp)"
  trap 'rm -f "$TMP_SETTINGS"' EXIT
  jq '. + {
    "editor.fontFamily": "'\''PlemolJP Console NF'\'', monospace",
    "terminal.integrated.fontFamily": "'\''PlemolJP Console NF'\''",
    "editor.fontSize": 13,
    "editor.fontLigatures": true,
    "editor.minimap.enabled": false,
    "editor.smoothScrolling": true,
    "workbench.startupEditor": "none",
    "window.titleBarStyle": "custom",
    "workbench.colorTheme": "Tokyo Night"
  }' "${AG_SETTINGS}" > "${TMP_SETTINGS}"
  mv "${TMP_SETTINGS}" "${AG_SETTINGS}"
fi

# --- Symlink workstation-context AI skill (if run from repo) ---
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_SRC="${REPO_ROOT}/skills/workstation-context"
if [[ -d "${SKILL_SRC}" ]]; then
  mkdir -p "${HOME}/.agents/skills"
  ln -sfn "${SKILL_SRC}" "${HOME}/.agents/skills/workstation-context"
  echo "Linked skill: ~/.agents/skills/workstation-context -> ${SKILL_SRC}"
fi

echo "Antigravity module complete."
