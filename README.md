# 🔔 Claude Code Sound Hooks

Modern notification sounds (Material Design) for **Claude Code** — hear it when it needs you, when it finishes a task, and when something goes wrong.

## What it does

Configures up to 4 hooks in `~/.claude/settings.json`. Each hook plays a `.wav` of your choice when one of these events fires:

| Event | Fires when |
|---|---|
| `PermissionRequest` | Claude asks approval to run a tool |
| `Notification` | System calls you (idle, input needed) |
| `Stop` | Claude finished its response — your turn |
| `StopFailure` | Turn ended with an error |

The repo ships **40 sounds** from Google's [Material Design Sound Resources](https://m2.material.io/design/sound/sound-resources.html) (CC-BY 4.0) — pick whichever you want per event in [`config.json`](./config.json).

## Prerequisites

- **Claude Code** ([claude.com/claude-code](https://claude.com/claude-code))
- **Windows:** PowerShell 5.1+ (ships with Windows)
- **macOS:** nothing extra (`afplay` is built-in)
- **Linux:** `paplay` (pulseaudio) or `aplay` (alsa-utils), plus `jq` for the installer

## Install

```bash
git clone https://github.com/guilhermebvdm/claude-code-sounds-gbvdm.git
cd claude-code-sounds-gbvdm
```

(Optional — edit `config.json` first to pick different sounds. See **Customize** below.)

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS / Linux

```bash
bash install.sh
```

### After installing

1. Open Claude Code
2. Type `/hooks` and press Enter → close the menu with Esc (this reloads the config without restarting)
3. Done — sounds will fire on the next event

## Customize

Edit [`config.json`](./config.json) before running the installer. Each event has two fields: `enabled` (true/false) and `sound` (any filename from `sounds/`).

```json
{
  "events": {
    "PermissionRequest": { "enabled": true, "sound": "ui_refresh-feed.wav" },
    "Notification":      { "enabled": true, "sound": "navigation_backward-selection-minimal.wav" },
    "Stop":              { "enabled": true, "sound": "navigation_selection-complete-celebration.wav" },
    "StopFailure":       { "enabled": true, "sound": "alert_error-02.wav" }
  }
}
```

**Pick a different sound:** change `sound` to any `.wav` in [`sounds/`](./sounds/). The installer validates that the file exists before applying.

**Disable an event:** set `enabled` to `false`. The installer skips it (the `sound` field is preserved, so re-enabling is one flag flip away).

```json
{ "events": { "StopFailure": { "enabled": false, "sound": "alert_error-02.wav" } } }
```

**Re-run anytime:** running the installer again overwrites the 4 hooks in `settings.json` (other settings are preserved, plus a timestamped backup is created on every run).

## Sound catalog (40 files in `sounds/`)

| Category | Examples |
|---|---|
| **Hero** (6) | `hero_decorative-celebration-01..03.wav`, `hero_simple-celebration-01..03.wav` |
| **Alerts & Notifications** (10) | `alarm_gentle`, `alert_simple`, `alert_high-intensity`, `notification_ambient`, `notification_decorative-01/02`, `notification_simple-01/02`, `notification_high-intensity`, `ringtone_minimal` |
| **Primary System** (15) | `navigation_*` (backward/forward selection ± minimal, hover-tap, selection-complete-celebration), `state-change_confirm-up/down`, `ui_camera-shutter`, `ui_lock`, `ui_unlock`, `ui_tap-variant-01..04` |
| **Secondary System** (9) | `alert_error-01..03`, `navigation-cancel`, `navigation_transition-left/right`, `navigation_unavailable-selection`, `ui_loading`, `ui_refresh-feed` |

Run `ls sounds/` to see all filenames, or double-click any `.wav` to preview it.

Want sounds from elsewhere? Drop your own `.wav` in `sounds/` and reference it in `config.json` — the installer accepts any filename it finds there.

## How it works

The installer:

1. Reads `config.json` and validates that each referenced `.wav` exists in `sounds/`
2. Copies the entire `sounds/` folder to `~/.claude/sounds/claude-code-sounds-gbvdm/`
3. Backs up `~/.claude/settings.json` (timestamped)
4. Merges the resulting hooks into `~/.claude/settings.json` (preserves everything else)

## Uninstall

Manually edit `~/.claude/settings.json` and remove the blocks under `"hooks"` you no longer want. Delete `~/.claude/sounds/claude-code-sounds-gbvdm/` to remove the `.wav` files.

## Manual snippet

If you'd rather not run the installer, copy [`settings.snippet.json`](./settings.snippet.json) and merge it manually into `~/.claude/settings.json` (adjust the `.wav` path in each `command` field for your OS).

## Credits

- Sounds: [Material Design Sound Resources](https://m2.material.io/design/sound/sound-resources.html) — © Google, licensed CC-BY 4.0. See [ATTRIBUTION.md](./ATTRIBUTION.md).
- Code: MIT — see [LICENSE](./LICENSE).
