#!/usr/bin/env bash
# Installs Claude Code sound hooks on macOS / Linux.
# Detects the OS, picks the right audio player, prompts for confirmation,
# then copies 4 .wav files to ~/.claude/sounds/claude-code-sounds-gbvdm/
# and merges 4 hooks into ~/.claude/settings.json.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${HOME}/.claude"
SOUNDS_DIR="${CLAUDE_DIR}/sounds/claude-code-sounds-gbvdm"
SETTINGS="${CLAUDE_DIR}/settings.json"

OS_NAME="$(uname -s)"
case "$OS_NAME" in
    Darwin)
        OS_LABEL="macOS"
        if command -v afplay >/dev/null 2>&1; then
            PLAYER_BIN="afplay"
            PLAYER_LABEL="afplay (built-in on macOS)"
        else
            echo "ERROR: afplay not found (it ships with macOS by default)." >&2
            exit 1
        fi
        ;;
    Linux)
        OS_LABEL="Linux"
        if command -v paplay >/dev/null 2>&1; then
            PLAYER_BIN="paplay"
            PLAYER_LABEL="paplay (pulseaudio)"
        elif command -v aplay >/dev/null 2>&1; then
            PLAYER_BIN="aplay -q"
            PLAYER_LABEL="aplay (alsa-utils)"
        else
            cat >&2 <<EOF
ERROR: no audio player found. Install one of:
  Ubuntu/Debian: sudo apt install pulseaudio-utils     # for paplay
                 sudo apt install alsa-utils           # for aplay
  Fedora:        sudo dnf install pulseaudio-utils
  Arch:          sudo pacman -S alsa-utils
EOF
            exit 1
        fi
        ;;
    *)
        echo "ERROR: unsupported OS: $OS_NAME" >&2
        echo "If you are on Windows, run install.ps1 instead." >&2
        exit 1
        ;;
esac

if ! command -v jq >/dev/null 2>&1; then
    cat >&2 <<EOF
ERROR: 'jq' is required to merge settings.json safely.
  macOS:   brew install jq
  Ubuntu:  sudo apt install jq
  Fedora:  sudo dnf install jq
  Arch:    sudo pacman -S jq
EOF
    exit 1
fi

cat <<EOF

Claude Code Sound Hooks - Installer
====================================

Detected OS:        ${OS_LABEL} (${OS_NAME})
Audio player:       ${PLAYER_LABEL}
Claude config dir:  ${CLAUDE_DIR}
Sounds destination: ${SOUNDS_DIR}
Settings file:      ${SETTINGS}

This installer will:
  1. Create ${SOUNDS_DIR}
  2. Copy 4 .wav files there
  3. Backup current settings.json (if any)
  4. Merge 4 hooks into settings.json (preserves existing keys)

EOF

read -r -p "Continue? [Y/n] " resp
case "${resp:-Y}" in
    y|Y|yes|Yes|YES) ;;
    *) echo "Aborted."; exit 1 ;;
esac

mkdir -p "$CLAUDE_DIR" "$SOUNDS_DIR"
cp "${SCRIPT_DIR}/sounds/"*.wav "${SOUNDS_DIR}/"
wav_count=$(find "$SOUNDS_DIR" -maxdepth 1 -name '*.wav' | wc -l | tr -d ' ')
echo "[OK] Copied ${wav_count} .wav files to ${SOUNDS_DIR}"

if [ -f "$SETTINGS" ]; then
    backup="${SETTINGS}.bak-$(date +%Y%m%d-%H%M%S)"
    cp "$SETTINGS" "$backup"
    echo "[OK] Backed up settings.json to ${backup}"
else
    echo "{}" > "$SETTINGS"
    echo "[INFO] settings.json did not exist; created an empty one."
fi

build_cmd() {
    # Outputs the shell command string to play a given .wav.
    # Path is single-quoted so spaces are safe.
    printf "%s '%s/%s'" "$PLAYER_BIN" "$SOUNDS_DIR" "$1"
}

P_CMD="$(build_cmd "notification_ambient.wav")"
N_CMD="$(build_cmd "navigation_backward-selection-minimal.wav")"
S_CMD="$(build_cmd "navigation_selection-complete-celebration.wav")"
F_CMD="$(build_cmd "alert_error-02.wav")"

tmp="$(mktemp)"
jq \
  --arg p "$P_CMD" \
  --arg n "$N_CMD" \
  --arg s "$S_CMD" \
  --arg f "$F_CMD" \
  '
    .hooks = (.hooks // {}) |
    .hooks.PermissionRequest = [{hooks:[{type:"command", command:$p, async:true}]}] |
    .hooks.Notification      = [{hooks:[{type:"command", command:$n, async:true}]}] |
    .hooks.Stop              = [{hooks:[{type:"command", command:$s, async:true}]}] |
    .hooks.StopFailure       = [{hooks:[{type:"command", command:$f, async:true}]}]
  ' "$SETTINGS" > "$tmp"

mv "$tmp" "$SETTINGS"
echo "[OK] Merged 4 hooks into ${SETTINGS}"

cat <<EOF

[DONE] Installation complete.

Next steps:
  1. Open Claude Code
  2. Type '/hooks' and press Enter; close the menu with Esc
     (this reloads the config without restarting)
  3. Sounds will fire on the next event
EOF
