#Requires -Version 5.1
<#
.SYNOPSIS
  Installs Claude Code sound hooks on Windows.
.DESCRIPTION
  Reads config.json (which maps each event to a .wav filename in sounds/),
  copies sounds/ into ~/.claude/sounds/claude-code-sounds-gbvdm/, and merges
  the resulting hooks into ~/.claude/settings.json. Existing settings are
  preserved; settings.json is backed up before modification. Set a value
  to null in config.json to skip that event.
#>
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigFile = Join-Path $ScriptDir "config.json"
$SoundsSource = Join-Path $ScriptDir "sounds"
$ClaudeDir = Join-Path $env:USERPROFILE ".claude"
$SoundsDest = Join-Path $ClaudeDir "sounds\claude-code-sounds-gbvdm"
$Settings = Join-Path $ClaudeDir "settings.json"

# --- Load and validate config ----------------------------------------------

if (-not (Test-Path $ConfigFile)) {
    Write-Error "config.json not found at $ConfigFile"
    exit 1
}

$config = Get-Content $ConfigFile -Raw | ConvertFrom-Json
if (-not ($config.PSObject.Properties.Name -contains "events")) {
    Write-Error "config.json missing 'events' object"
    exit 1
}

$validEvents = @("PermissionRequest", "Notification", "Stop", "StopFailure")
$enabledEvents = [ordered]@{}
$skipped = @()

foreach ($evt in $validEvents) {
    if (-not ($config.events.PSObject.Properties.Name -contains $evt)) {
        $skipped += "${evt}: not in config"
        continue
    }
    $entry = $config.events.$evt
    if (-not $entry.enabled) {
        $skipped += "${evt}: disabled (enabled=false)"
        continue
    }
    $wav = $entry.sound
    if ($null -eq $wav -or $wav -eq "") {
        Write-Error "${evt} is enabled but 'sound' is empty"
        exit 1
    }
    $wavPath = Join-Path $SoundsSource $wav
    if (-not (Test-Path $wavPath)) {
        Write-Error "Sound file not found for ${evt}: $wav (looked in $SoundsSource)"
        exit 1
    }
    $enabledEvents[$evt] = $wav
}

# --- Show plan and confirm -------------------------------------------------

$totalWavs = (Get-ChildItem -Path $SoundsSource -Filter *.wav).Count

Write-Host ""
Write-Host "Claude Code Sound Hooks - Installer"
Write-Host "===================================="
Write-Host ""
Write-Host "Detected OS:        Windows (PowerShell $($PSVersionTable.PSVersion))"
Write-Host "Claude config dir:  $ClaudeDir"
Write-Host "Sounds destination: $SoundsDest"
Write-Host "Settings file:      $Settings"
Write-Host ""
Write-Host "Event mapping (from config.json):"
foreach ($evt in $enabledEvents.Keys) {
    Write-Host ("  {0,-18} -> {1}" -f $evt, $enabledEvents[$evt])
}
if ($skipped.Count -gt 0) {
    Write-Host ""
    Write-Host "Skipped events:"
    foreach ($s in $skipped) { Write-Host "  $s" }
}
Write-Host ""
Write-Host "This installer will:"
Write-Host "  1. Create $SoundsDest"
Write-Host "  2. Copy $totalWavs .wav files there"
Write-Host "  3. Backup current settings.json (if any)"
Write-Host "  4. Merge $($enabledEvents.Count) hook(s) into settings.json (preserves existing keys)"
Write-Host ""

$resp = Read-Host "Continue? [Y/n]"
if ($resp -and $resp -notmatch '^(y|Y|yes|Yes)$') {
    Write-Host "Aborted."
    exit 1
}

# --- Apply -----------------------------------------------------------------

if (-not (Test-Path $ClaudeDir)) {
    New-Item -ItemType Directory -Path $ClaudeDir -Force | Out-Null
}
New-Item -ItemType Directory -Path $SoundsDest -Force | Out-Null
Copy-Item -Path (Join-Path $SoundsSource "*.wav") -Destination $SoundsDest -Force
Write-Host "[OK] Copied $totalWavs .wav files to $SoundsDest"

if (Test-Path $Settings) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$Settings.bak-$stamp"
    Copy-Item -Path $Settings -Destination $backup
    Write-Host "[OK] Backed up settings.json to $backup"
    $settingsObj = Get-Content $Settings -Raw | ConvertFrom-Json
} else {
    Write-Host "[INFO] settings.json does not exist; creating new one."
    $settingsObj = [PSCustomObject]@{}
}

function New-HookEntry {
    param([string]$WavName)
    $wavPath = Join-Path $SoundsDest $WavName
    $cmd = "powershell -NoProfile -Command `"(New-Object Media.SoundPlayer '$wavPath').PlaySync()`""
    return [PSCustomObject]@{
        hooks = @(
            [PSCustomObject]@{
                type    = "command"
                command = $cmd
                async   = $true
            }
        )
    }
}

if (-not ($settingsObj.PSObject.Properties.Name -contains "hooks")) {
    $settingsObj | Add-Member -NotePropertyName "hooks" -NotePropertyValue ([PSCustomObject]@{})
}

foreach ($evt in $enabledEvents.Keys) {
    $entry = New-HookEntry -WavName $enabledEvents[$evt]
    if ($settingsObj.hooks.PSObject.Properties.Name -contains $evt) {
        Write-Host "[INFO] '$evt' hook exists; replacing."
        $settingsObj.hooks.$evt = @($entry)
    } else {
        $settingsObj.hooks | Add-Member -NotePropertyName $evt -NotePropertyValue @($entry)
    }
}

$settingsObj | ConvertTo-Json -Depth 100 | Set-Content -Path $Settings -Encoding UTF8
Write-Host "[OK] Merged $($enabledEvents.Count) hook(s) into settings.json"

Write-Host ""
Write-Host "[DONE] Installation complete."
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Open Claude Code"
Write-Host "  2. Type '/hooks' and press Enter; close the menu with Esc"
Write-Host "  3. Sounds will fire on the next event"
Write-Host ""
