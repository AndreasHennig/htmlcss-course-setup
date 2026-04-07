<# 
  File: setup-webcourse-machine.ps1

  Setup script for web course machines
  - Installs VSCodium via winget
  - Installs LiveServer extension
  - Cleans up taskbar (widgets, Copilot, News & Interests)
  - Disables suggestions in Start menu / Explorer
  - Sets Edge start page to https://wiki.selfhtml.org/
  - Disables AI features / telemetry in VSCodium as far as possible

  Recommendation:
  - Run PowerShell "As Administrator".
  - Execute this script in the Windows user account that the kids will use.
#>

Write-Host "=== Web course setup is starting... ===" -ForegroundColor Cyan

# --- 0. Check if script is running with administrative privileges ---
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$IsAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $IsAdmin) {
    Write-Warning "It is recommended to run this script as Administrator (right-click PowerShell -> 'Run as administrator')."
    Write-Host "The script will continue, but winget installations may fail without elevated rights." -ForegroundColor Yellow
}


# --- 1. Install VSCodium via winget ---
Write-Host "`n[1/6] Installing VSCodium via winget..." -ForegroundColor Cyan

# Check if winget is available
if (Get-Command winget -ErrorAction SilentlyContinue) {
    # Check if VSCodium is already installed
    $vscodiumInstalled = winget list --id VSCodium.VSCodium -e | Select-String "VSCodium"

    if (-not $vscodiumInstalled) {
        winget install --id VSCodium.VSCodium -e `
            --silent --accept-package-agreements --accept-source-agreements
    } else {
        Write-Host "VSCodium is already installed. Skipping installation." -ForegroundColor DarkGray
    }
} else {
    Write-Warning "winget is not available on this system. VSCodium may need to be installed manually."
}

# Small delay to let the installation finish properly
Start-Sleep -Seconds 5


# --- 2. Install LiveServer extension in VSCodium ---
Write-Host "`n[2/6] Installing Live Server extension in VSCodium..." -ForegroundColor Cyan

$codiumCmd = Join-Path $env:LOCALAPPDATA "Programs\VSCodium\bin\codium.cmd"
$codiumExe = Join-Path $env:LOCALAPPDATA "Programs\VSCodium\VSCodium.exe"

if (Test-Path $codiumCmd) {
    # Normal case: codium command is available
    & $codiumCmd --install-extension ritwickdey.LiveServer --force
} elseif (Get-Command codium -ErrorAction SilentlyContinue) {
    # codium is in PATH
    codium --install-extension ritwickdey.LiveServer --force
} elseif (Test-Path $codiumExe) {
    # Fallback: start VSCodium once to create the profile, then try again
    Start-Process $codiumExe
    Start-Sleep -Seconds 10
    if (Test-Path $codiumCmd) {
        & $codiumCmd --install-extension ritwickdey.LiveServer --force
    } else {
        Write-Warning "Could not find codium binary. Please install Live Server manually via VSCodium later."
    }
} else {
    Write-Warning "VSCodium does not seem to be installed or is not found. Please check the installation."
}


# --- 3. Clean up taskbar (widgets, Copilot, News & Interests) ---
Write-Host "`n[3/6] Cleaning up taskbar (Widgets, Copilot, News & Interests)..." -ForegroundColor Cyan

$explorerAdvanced = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
New-Item -Path $explorerAdvanced -Force | Out-Null

# Windows 11: hide widgets button
New-ItemProperty -Path $explorerAdvanced -Name "TaskbarDa" -Value 0 -PropertyType DWord -Force | Out-Null

# Windows 11: hide Chat/Copilot button
New-ItemProperty -Path $explorerAdvanced -Name "TaskbarMn" -Value 0 -PropertyType DWord -Force | Out-Null

# Windows Copilot: disable via policy (if supported)
$copilotPolicy = "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot"
New-Item -Path $copilotPolicy -Force | Out-Null
New-ItemProperty -Path $copilotPolicy -Name "TurnOffWindowsCopilot" -Value 1 -PropertyType DWord -Force | Out-Null

# Windows 10: hide News & Interests in taskbar
$feedsPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds"
New-Item -Path $feedsPath -Force | Out-Null
# 2 = fully hidden
New-ItemProperty -Path $feedsPath -Name "ShellFeedsTaskbarViewMode" -Value 2 -PropertyType DWord -Force | Out-Null


# --- 4. Disable suggestions in Start menu / Explorer ---
Write-Host "`n[4/6] Disabling suggestions in Start menu and File Explorer..." -ForegroundColor Cyan

# Explorer: hide "Sync Provider" notifications (OneDrive/ads)
New-ItemProperty -Path $explorerAdvanced -Name "ShowSyncProviderNotifications" -Value 0 -PropertyType DWord -Force | Out-Null

# ContentDeliveryManager: disable various suggestions/tips
$cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
New-Item -Path $cdmPath -Force | Out-Null

$cdmSettings = @(
    "SubscribedContent-310093Enabled",   # Start menu suggestions
    "SubscribedContent-338389Enabled",   # Tips
    "SubscribedContent-338393Enabled",   # Recommendations
    "SubscribedContent-353694Enabled",
    "SubscribedContent-353696Enabled"
)

foreach ($name in $cdmSettings) {
    New-ItemProperty -Path $cdmPath -Name $name -Value 0 -PropertyType DWord -Force | Out-Null
}


# --- 5. Set Edge start page to https://wiki.selfhtml.org/ ---
Write-Host "`n[5/6] Setting Edge start page to https://wiki.selfhtml.org/ ..." -ForegroundColor Cyan

$edgePolicyPath = "HKCU:\Software\Policies\Microsoft\Edge"
New-Item -Path $edgePolicyPath -Force | Out-Null

$startUrl = "https://wiki.selfhtml.org/"

# On startup, open a set of URLs (RestoreOnStartupURLs)
# 4 = open list of URLs
New-ItemProperty -Path $edgePolicyPath -Name "RestoreOnStartup" -Value 4 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $edgePolicyPath -Name "RestoreOnStartupURLs" -Value $startUrl -PropertyType MultiString -Force | Out-Null

# Set homepage button and new tab page to the same URL
New-ItemProperty -Path $edgePolicyPath -Name "HomepageLocation" -Value $startUrl -PropertyType String -Force | Out-Null
New-ItemProperty -Path $edgePolicyPath -Name "NewTabPageLocation" -Value $startUrl -PropertyType String -Force | Out-Null


# --- 6. VSCodium: disable AI-like features / telemetry ---
Write-Host "`n[6/6] Configuring VSCodium (disable telemetry and AI-like features)..." -ForegroundColor Cyan

$settingsDir  = Join-Path $env:APPDATA "VSCodium\User"
$settingsPath = Join-Path $settingsDir "settings.json"

# Ensure settings directory exists
if (!(Test-Path $settingsDir)) {
    New-Item -Path $settingsDir -ItemType Directory -Force | Out-Null
}

# Base settings to reduce telemetry and AI-like features
$newSettings = @{
    "telemetry.telemetryLevel"                   = "off"
    "workbench.enableExperiments"                = $false
    "extensions.autoCheckUpdates"                = $false
    "extensions.autoUpdate"                      = $false
    "extensions.showRecommendationsOnlyOnDemand" = $true

    # Disable inline suggestions (can feel "AI-like")
    "editor.inlineSuggest.enabled"               = $false

    # If GitHub Copilot or similar is installed later, keep it disabled by default
    "github.copilot.enable"                      = @{ "*" = $false }
}

# Merge with existing settings.json if present
if (Test-Path $settingsPath) {
    try {
        $existing = Get-Content $settingsPath -Raw | ConvertFrom-Json
    } catch {
        Write-Warning "Could not read existing settings.json. Overwriting the file with new settings."
        $existing = $null
    }

    if ($existing -ne $null) {
        foreach ($key in $newSettings.Keys) {
            $existing | Add-Member -MemberType NoteProperty -Name $key -Value $newSettings[$key] -Force
        }
        $existing | ConvertTo-Json -Depth 5 | Set-Content -Path $settingsPath -Encoding UTF8
    } else {
        $newSettings | ConvertTo-Json -Depth 5 | Set-Content -Path $settingsPath -Encoding UTF8
    }
} else {
    $newSettings | ConvertTo-Json -Depth 5 | Set-Content -Path $settingsPath -Encoding UTF8
}


# --- Restart Explorer so taskbar changes take effect ---
Write-Host "`nRestarting Windows Explorer so taskbar changes take effect..." -ForegroundColor Cyan
try {
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Start-Process explorer.exe
} catch {
    Write-Warning "Explorer could not be restarted automatically. You may need to sign out and sign in again."
}

Write-Host "`n=== Setup finished. This machine is now prepared for the web course. ===" -ForegroundColor Green
Write-Host "Note: Run this script in every Windows user account that will be used by the kids." -ForegroundColor Yellow