# 🔔 Claude Code Sound Hooks

Modern notification sounds (Material Design) for **Claude Code** — hear it when it needs you, when it finishes a task, and when something goes wrong.

## What it does

Configures 4 hooks in `~/.claude/settings.json` that play distinct sounds for each event:

| Event | Sound | Fires when |
|---|---|---|
| `PermissionRequest` | `notification_ambient.wav` | Claude asks approval to run a tool |
| `Notification` | `navigation_backward-selection-minimal.wav` | System calls you (idle, input needed) |
| `Stop` | `navigation_selection-complete-celebration.wav` | Claude finished its response — your turn |
| `StopFailure` | `alert_error-02.wav` | Turn ended with an error |

All 4 sounds are from Google's [Material Design Sound Resources](https://m2.material.io/design/sound/sound-resources.html) (CC-BY 4.0) — mid-range, no piercing highs.

## Prerequisites

- **Claude Code** ([claude.com/claude-code](https://claude.com/claude-code))
- **Windows:** PowerShell 5.1+ (ships with Windows)
- **macOS:** nothing extra (`afplay` is built-in)
- **Linux:** `paplay` (pulseaudio) or `aplay` (alsa-utils), `jq` for the installer

## Install

### Windows

```powershell
git clone https://github.com/guilhermebvdm/claude-code-sounds-gbvdm.git
cd claude-code-sounds-gbvdm
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS / Linux

```bash
git clone https://github.com/guilhermebvdm/claude-code-sounds-gbvdm.git
cd claude-code-sounds-gbvdm
bash install.sh
```

### After installing

1. Open Claude Code
2. Type `/hooks` and press Enter → close the menu with Esc (this reloads the config without restarting)
3. Done — sounds will fire on the next action

## How it works

The installer:

1. Copies the 4 `.wav` files to `~/.claude/sounds/claude-code-sounds-gbvdm/`
2. **Merges** the 4 hooks into `~/.claude/settings.json` (preserves everything else)
3. Creates a backup of settings.json before any change

## Customize sounds

The 4 bundled sounds are just a **minimal curation** — the official Material Design pack has **39 sounds** across 4 categories:

- **Hero Sounds** (celebrations)
- **Alerts and Notifications**
- **Primary System Sounds** (UI tap, navigation, lock/unlock)
- **Secondary System Sounds** (errors, cancel, loading)

Download the full pack (~19 MB, CC-BY 4.0):

```bash
curl -L -o material-design-sounds.zip "https://archive.org/compress/material-design-sound-resources/formats=WAVE&file=/material-design-sound-resources.zip"
```

Then point the desired `.wav` path in the `command` field of each hook in `~/.claude/settings.json`. Other free sources:

- [mixkit.co/free-sound-effects/notification](https://mixkit.co/free-sound-effects/notification/) — Slack/Discord style
- [notificationsounds.com](https://notificationsounds.com/) — "Calm", "Subtle", "Soft" categories

## Uninstall

Manually edit `~/.claude/settings.json` and remove the 4 blocks under `"hooks"`. The `.wav` files live in `~/.claude/sounds/claude-code-sounds-gbvdm/` — feel free to delete the folder.

## Manual snippet

If you'd rather not run the installer, copy [`settings.snippet.json`](./settings.snippet.json) and merge it manually into `~/.claude/settings.json` (note: adjust the `.wav` path in each `command` field for your OS).

## Credits

- Sounds: [Material Design Sound Resources](https://m2.material.io/design/sound/sound-resources.html) — © Google, licensed CC-BY 4.0. See [ATTRIBUTION.md](./ATTRIBUTION.md).
- Code: MIT — see [LICENSE](./LICENSE).
