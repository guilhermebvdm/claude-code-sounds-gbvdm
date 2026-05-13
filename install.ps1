#Requires -Version 5.1
<#
.SYNOPSIS
  Installs Claude Code sound hooks on Windows.
.DESCRIPTION
  Copies 4 .wav files to ~/.claude/sounds/claude-code-sounds-gbvdm/ and
  merges 4 hooks (PermissionRequest, Notification, Stop, StopFailure) into
  ~/.claude/settings.json. A timestamped backup of settings.json is created
  before any modification.
#>
$ErrorActionPreference = "Stop"

$ScriptDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$ClaudeDir  = Join-Path $env:USERPROFILE ".claude"
$SoundsDir  = Join-Path $ClaudeDir "sounds\claude-code-sounds-gbvdm"
$Settings   = Join-Path $ClaudeDir "settings.json"

Write-Host ""
Write-Host "Claude Code Sound Hooks - Installer"
Write-Host "===================================="
Write-Host ""
Write-Host "Detected OS:        Windows (PowerShell $($PSVersionTable.PSVersion))"
Write-Host "Claude config dir:  $ClaudeDir"
Write-Host "Sounds destination: $SoundsDir"
Write-Host "Settings file:      $Settings"
Write-Host ""
Write-Host "This installer will:"
Write-Host "  1. Create $SoundsDir"
Write-Host "  2. Copy 4 .wav files there"
Write-Host "  3. Backup current settings.json (if any)"
Write-Host "  4. Merge 4 hooks into settings.json (preserves existing keys)"
Write-Host ""

$resp = Read-Host "Continue? [Y/n]"
if ($resp -and $resp -notmatch '^(y|Y|yes|Yes)$') {
    Write-Host "Aborted."
    exit 1
}

# Ensure Claude config dir
if (-not (Test-Path $ClaudeDir)) {
    Write-Host "[INFO] $ClaudeDir does not exist. Creating."
    New-Item -ItemType Directory -Path $ClaudeDir -Force | Out-Null
}

# Create sounds dir + copy wavs
New-Item -ItemType Directory -Path $SoundsDir -Force | Out-Null
Copy-Item -Path (Join-Path $ScriptDir "sounds\*.wav") -Destination $SoundsDir -Force
$wavCount = (Get-ChildItem -Path $SoundsDir -Filter *.wav).Count
Write-Host "[OK] Copied $wavCount .wav files to $SoundsDir"

# Backup + load settings
if (Test-Path $Settings) {
    $stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$Settings.bak-$stamp"
    Copy-Item -Path $Settings -Destination $backup
    Write-Host "[OK] Backed up settings.json to $backup"
    $settingsObj = Get-Content $Settings -Raw | ConvertFrom-Json
} else {
    Write-Host "[INFO] settings.json does not exist. A new one will be created."
    $settingsObj = [PSCustomObject]@{}
}

# Hook factory
function New-HookEntry {
    param([string]$WavName)
    $wavPath = Join-Path $SoundsDir $WavName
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

# Ensure .hooks exists
if (-not ($settingsObj.PSObject.Properties.Name -contains "hooks")) {
    $settingsObj | Add-Member -NotePropertyName "hooks" -NotePropertyValue ([PSCustomObject]@{})
}

$eventMap = [ordered]@{
    "PermissionRequest" = "notification_ambient.wav"
    "Notification"      = "navigation_backward-selection-minimal.wav"
    "Stop"              = "navigation_selection-complete-celebration.wav"
    "StopFailure"       = "alert_error-02.wav"
}

foreach ($evt in $eventMap.Keys) {
    $entry = New-HookEntry -WavName $eventMap[$evt]
    if ($settingsObj.hooks.PSObject.Properties.Name -contains $evt) {
        Write-Host "[INFO] '$evt' hook exists; replacing."
        $settingsObj.hooks.$evt = @($entry)
    } else {
        $settingsObj.hooks | Add-Member -NotePropertyName $evt -NotePropertyValue @($entry)
    }
}

# Persist
$settingsObj | ConvertTo-Json -Depth 100 | Set-Content -Path $Settings -Encoding UTF8
Write-Host "[OK] Merged 4 hooks into settings.json"

Write-Host ""
Write-Host "[DONE] Installation complete."
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Open Claude Code"
Write-Host "  2. Type '/hooks' and press Enter; close the menu with Esc"
Write-Host "     (this reloads the config without restarting)"
Write-Host "  3. Sounds will fire on the next event"
Write-Host ""
