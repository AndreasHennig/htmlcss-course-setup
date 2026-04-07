# Web Course Machine Setup

This repository/script prepares Windows 10/11 machines for a web programming course for kids.

## What the script does

The PowerShell script `setup-webcourse-machine.ps1` automatically performs these steps:

1. **Install VSCodium**
   - Installs VSCodium via `winget` (if not already installed).

2. **Install Live Server extension**
   - Installs the VSCodium/VS Code extension `ritwickdey.LiveServer`.

3. **Clean up the taskbar**
   - Hides the Widgets button (Windows 11).
   - Hides the Chat/Copilot button (Windows 11).
   - Disables Copilot via policy (if supported).
   - Hides “News & Interests” on the taskbar (Windows 10).

4. **Disable suggestions and ads**
   - Disables “Sync Provider” notifications in Explorer (e.g. OneDrive suggestions/ads).
   - Turns off various Start menu / lockscreen suggestions, tips and recommendations (ContentDeliveryManager).

5. **Set Edge start page**
   - Sets the Microsoft Edge start page, new tab page and home button to `https://wiki.selfhtml.org/`.

6. **Configure VSCodium for the course**
   - Disables telemetry.
   - Disables experiments.
   - Disables automatic extension update checks and installs.
   - Shows extension recommendations only on demand.
   - Disables inline suggestions (AI-like inline completions).
   - Keeps GitHub Copilot (or similar) disabled by default if installed later.

---

## Requirements

- Windows 10 or Windows 11.
- Internet access (for `winget` and extension install).
- `winget` installed and available (default in current Windows versions).
- Script is executed in the **user account that the kids will use** (not only in an admin account).

Recommended, but not strictly required:
- Run PowerShell **“As Administrator”**, so `winget` can install software without issues.

---

## Usage

### 1. Provide the files

1. Copy `setup-webcourse-machine.ps1` to a USB stick or a network share.
2. On the target machine, copy it to a folder, e.g. `C:\temp\web-course-setup`.

### 2. Start PowerShell

1. In the Start menu, search for **“Windows PowerShell”** (or “PowerShell”).
2. Right-click → **“Run as administrator”**.
3. If you want to run the script inside the kids’ user account:
   - Log into that account and open PowerShell there.
   - Or make sure that account has enough rights for `winget` installs.

### 3. Temporarily allow script execution

If script execution is blocked, run this in the current PowerShell session:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process
```

This applies only to the current PowerShell window and does not permanently change system-wide policy.

4. Change to the script folder
Example:

```powershell
cd C:\temp\web-course-setup
```

5. Run the script

```powershell
.\setup-kursrechner.ps1
```

- Follow the messages/warnings shown in the PowerShell window.
- The script will install VSCodium (if needed), configure Edge, taskbar and VSCodium settings, and finally restart Explorer.

## Per machine / per user account
- Many registry settings are written under HKCU (Current User).
- Therefore, you should run the script in every user account that will be used by kids (e.g. coursekid1, coursekid2, ...).
- If all kids share the same Windows account (e.g. coursekid), running the script once in that account is enough.

## Post-setup checks
After the script finishes, you can verify:

1. VSCodium
- Can you start VSCodium?
- Under “Extensions”: Is “Live Server” installed?
- Under “Settings” → search for “telemetry”, “experiment”, “inline suggest”: are these options disabled as intended?

2. Edge
- When you open Microsoft Edge, does it start with https://wiki.selfhtml.org/?
- Does a new tab also open https://wiki.selfhtml.org/?
- Does the home button (if visible) go to the same URL?

3. Taskbar
- Are Widgets / News & Interests / Copilot buttons gone from the taskbar?

## Troubleshooting
- “winget is not available”
→ Windows is too old or the App Installer is missing.
Install winget manually, or install VSCodium manually.
- Live Server is not installed
→ Check if VSCodium was started at least once.
If necessary:
Start VSCodium.
Close it.
Run the script again, or install “Live Server” manually via the extension marketplace in VSCodium.
- Edge start page does not change
→ Central group policies (e.g. in a school domain) may override local settings.
In that case you may not be able to change the homepage locally.

## Customization
If you want to adjust the script, check the header and the configuration sections in setup-kursrechner.ps1. Common changes:

- Different Edge start page (variable $startUrl).
- Additional VSCode/VSCodium settings in the section
“VSCodium: disable AI-like features / telemetry”.
- Enabling or disabling more taskbar elements or Windows features via registry.