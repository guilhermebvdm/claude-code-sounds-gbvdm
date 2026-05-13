#!/usr/bin/env bash
# Installs Claude Code sound hooks on macOS / Linux.
# Reads config.json (mapping events -> .wav filenames in sounds/), copies
# sounds/ into ~/.claude/sounds/claude-code-sounds-gbvdm/, and merges hooks
# into ~/.claude/settings.json. Set a value to null in config.json to skip
# that event.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.json"
SOUNDS_SRC="${SCRIPT_DIR}/sounds"
CLAUDE_DIR="${HOME}/.claude"
SOUNDS_DEST="${CLAUDE_DIR}/sounds/claude-code-sounds-gbvdm"
SETTINGS="${CLAUDE_DIR}/settings.json"

# --- Detect OS + audio player ---------------------------------------------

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
ERROR: 'jq' is required to read config.json and merge settings.json.
  macOS:   brew install jq
  Ubuntu:  sudo apt install jq
  Fedora:  sudo dnf install jq
  Arch:    sudo pacman -S jq
EOF
    exit 1
fi

# --- Load and validate config ----------------------------------------------

if [ ! -f "$CONFIG_FILE" ]; then
    echo "ERROR: config.json not found at $CONFIG_FILE" >&2
    exit 1
fi

if ! jq -e '.events' "$CONFIG_FILE" >/dev/null 2>&1; then
    echo "ERROR: config.json missing 'events' object" >&2
    exit 1
fi

VALID_EVENTS=(PermissionRequest Notification Stop StopFailure)
declare -a ENABLED_EVENTS ENABLED_WAVS SKIPPED

for evt in "${VALID_EVENTS[@]}"; do
    if ! jq -e --arg e "$evt" '.events[$e]' "$CONFIG_FILE" >/dev/null 2>&1; then
        SKIPPED+=("${evt}: not in config")
        continue
    fi
    enabled="$(jq -r --arg e "$evt" '.events[$e].enabled' "$CONFIG_FILE")"
    if [ "$enabled" != "true" ]; then
        SKIPPED+=("${evt}: disabled (enabled=false)")
        continue
    fi
    wav="$(jq -r --arg e "$evt" '.events[$e].sound // ""' "$CONFIG_FILE")"
    if [ -z "$wav" ] || [ "$wav" = "null" ]; then
        echo "ERROR: ${evt} is enabled but 'sound' is empty" >&2
        exit 1
    fi
    if [ ! -f "${SOUNDS_SRC}/${wav}" ]; then
        echo "ERROR: sound file not found for ${evt}: ${wav} (looked in ${SOUNDS_SRC})" >&2
        exit 1
    fi
    ENABLED_EVENTS+=("$evt")
    ENABLED_WAVS+=("$wav")
done

total_wavs=$(find "$SOUNDS_SRC" -maxdepth 1 -name '*.wav' | wc -l | tr -d ' ')

# --- Show plan and confirm -------------------------------------------------

cat <<EOF

Claude Code Sound Hooks - Installer
====================================

Detected OS:        ${OS_LABEL} (${OS_NAME})
Audio player:       ${PLAYER_LABEL}
Claude config dir:  ${CLAUDE_DIR}
Sounds destination: ${SOUNDS_DEST}
Settings file:      ${SETTINGS}

Event mapping (from config.json):
EOF

for i in "${!ENABLED_EVENTS[@]}"; do
    printf "  %-18s -> %s\n" "${ENABLED_EVENTS[$i]}" "${ENABLED_WAVS[$i]}"
done

if [ "${#SKIPPED[@]}" -gt 0 ]; then
    echo ""
    echo "Skipped events:"
    for s in "${SKIPPED[@]}"; do echo "  $s"; done
fi

cat <<EOF

This installer will:
  1. Create ${SOUNDS_DEST}
  2. Copy ${total_wavs} .wav files there
  3. Backup current settings.json (if any)
  4. Merge ${#ENABLED_EVENTS[@]} hook(s) into settings.json (preserves existing keys)

EOF

read -r -p "Continue? [Y/n] " resp
case "${resp:-Y}" in
    y|Y|yes|Yes|YES) ;;
    *) echo "Aborted."; exit 1 ;;
esac

# --- Apply -----------------------------------------------------------------

mkdir -p "$CLAUDE_DIR" "$SOUNDS_DEST"
cp "${SOUNDS_SRC}/"*.wav "${SOUNDS_DEST}/"
echo "[OK] Copied ${total_wavs} .wav files to ${SOUNDS_DEST}"

if [ -f "$SETTINGS" ]; then
    backup="${SETTINGS}.bak-$(date +%Y%m%d-%H%M%S)"
    cp "$SETTINGS" "$backup"
    echo "[OK] Backed up settings.json to ${backup}"
else
    echo "{}" > "$SETTINGS"
    echo "[INFO] settings.json did not exist; created an empty one."
fi

# Build a jq filter that assigns each enabled event in turn.
filter='.hooks = (.hooks // {})'
args=()
for i in "${!ENABLED_EVENTS[@]}"; do
    evt="${ENABLED_EVENTS[$i]}"
    wav="${ENABLED_WAVS[$i]}"
    cmd_value="${PLAYER_BIN} '${SOUNDS_DEST}/${wav}'"
    var="cmd_${i}"
    filter+=" | .hooks.\"${evt}\" = [{hooks:[{type:\"command\", command:\$${var}, async:true}]}]"
    args+=(--arg "$var" "$cmd_value")
done

tmp="$(mktemp)"
jq "${args[@]}" "$filter" "$SETTINGS" > "$tmp"
mv "$tmp" "$SETTINGS"
echo "[OK] Merged ${#ENABLED_EVENTS[@]} hook(s) into ${SETTINGS}"

cat <<EOF

[DONE] Installation complete.

Next steps:
  1. Open Claude Code
  2. Type '/hooks' and press Enter; close the menu with Esc
  3. Sounds will fire on the next event
EOF
