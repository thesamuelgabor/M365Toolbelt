<p align="center">
  <img src="assets/logo.png" width="96" alt="M365 Toolbelt logo">
</p>

<h1 align="center">M365 Toolbelt</h1>

<p align="center">
  <b>Your M365 &amp; Intune admin tools, one click away.</b><br>
  A launcher and updater for community PowerShell tools and modules: no more hunting for "how did I start that script again?"
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%20%7C%207-0EA5E9" alt="PowerShell 5.1 | 7">
  <img src="https://img.shields.io/badge/platform-Windows-06B6D4" alt="Windows">
  <img src="https://img.shields.io/badge/license-MIT-14B8A6" alt="MIT">
</p>

<p align="center">
  <img src="docs/images/tools-light.png" width="860" alt="M365 Toolbelt - My tools">
</p>

## Why

Great admin tools such as [IntuneManagement](https://github.com/Micke-K/IntuneManagement) or
[DeviceOffboardingManager](https://github.com/ugurkocde/DeviceOffboardingManager) live on GitHub and in the PowerShell Gallery.
Each one installs and starts a little differently, some need PowerShell 7, some Windows PowerShell 5.1, some need extra modules,
and every new PC means setting it all up again.

M365 Toolbelt keeps them all on one belt:

- **One click to start a tool.** Each tool runs in the right PowerShell, in the right folder, with the modules it needs.
- **Add any tool by pasting a link.** GitHub repo, PowerShell Gallery page or package name. M365 Toolbelt detects the start script and the PowerShell version.
- **Catalog** of popular community tools you can add with one click.
- **Always up to date.** Tools are checked against GitHub releases and the PowerShell Gallery. Updates show a live progress bar.
- **PowerShell modules for M365 admins** (Microsoft.Graph, ExchangeOnlineManagement, MicrosoftTeams, …), installed and updated with progress, switchable on and off.
- **New PC in one command.** Installs PowerShell 7, your modules, your tools and a desktop shortcut.
- **Your look:** light, dark or "same as Windows", plus 9 accent colors.
- **No admin rights, no compiled code.** Plain PowerShell + WPF, everything installs per user.

<p align="center">
  <img src="docs/images/tools-dark.png" width="49%" alt="Dark theme with progress">
  <img src="docs/images/catalog.png" width="49%" alt="Catalog">
</p>
<p align="center">
  <img src="docs/images/add-tool.png" width="49%" alt="Add a tool">
  <img src="docs/images/modules-dark.png" width="49%" alt="PowerShell modules">
</p>

## Install

**Option 1: from GitHub (one line).** Open Windows PowerShell and run:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/thesamuelgabor/M365Toolbelt/main/install.ps1))) -Repo thesamuelgabor/M365Toolbelt
```

**Option 2: from a ZIP.** Download the latest [release](../../releases), unzip it and double-click **`Install.cmd`**.

The installer:

1. copies M365 Toolbelt to `%LOCALAPPDATA%\M365Toolbelt`,
2. installs PowerShell 7 with winget if it is missing,
3. installs the enabled PowerShell modules (Microsoft.Graph takes a few minutes the first time),
4. installs the tools in your toolbelt,
5. creates an **M365 Toolbelt** shortcut on the desktop and in the Start menu.

Running it again is safe: it updates M365 Toolbelt and keeps your tools and settings.

## Add a tool

1. Click **Add tool**.
2. Paste a GitHub repository URL, a PowerShell Gallery URL or a package name and click **Detect**.
3. Check the name, category, start script, PowerShell version and icon, then click **Add & install**.

Prefer a ready-made tool? Open the **Catalog** and click **Add**.

A tool that is just a command (for example `Connect-ExchangeOnline`) can be added with **PowerShell command**.

### tools.json

Everything you add is stored in `tools.json`. You can edit it by hand (Settings → Edit tools.json):

```json
{
  "id": "intune-management",
  "name": "Intune Management",
  "author": "Micke-K",
  "category": "Intune",
  "description": "Export, import, compare and document Intune configuration.",
  "host": "powershell",
  "icon": "intune",
  "color": "#0EA5E9",
  "iconFile": "Intune.ico",
  "url": "https://github.com/Micke-K/IntuneManagement",
  "requires": [ "Microsoft.Graph.Authentication" ],
  "source": { "type": "github", "repo": "Micke-K/IntuneManagement" },
  "launch": { "file": "Start-IntuneManagement.ps1", "arguments": "", "noExit": false }
}
```

| Field | Meaning |
|---|---|
| `host` | `powershell` = Windows PowerShell 5.1, `pwsh` = PowerShell 7 |
| `source.type` | `github` (downloads the latest release, or the latest commit if there are no releases), `psgallery-script`, `psgallery-module`, `none` (command only) |
| `source.mode` / `source.branch` | GitHub only: `release`, `branch` or `auto` (default), and which branch |
| `launch.file` / `launch.command` | Script to run (relative to the tool folder) or a command |
| `launch.noExit` | Keep the console open after the tool finishes |
| `requires` | Modules installed together with the tool |
| `icon` | `intune`, `devices`, `offboard`, `assignment`, `report`, `diagnostics`, `shield`, `graph`, `mail`, `teams`, `sharepoint`, `cloud`, `terminal`, `script`, `wrench`, `package`, `key`, `users`, `search`, `chart`, `folder`, `fingerprint` |
| `iconFile` | Optional image or .ico inside the tool folder, shown instead of the icon |

## Same toolbelt on every PC / for the whole team

Settings → **Sync your tool list** → choose a OneDrive or SharePoint folder. `tools.json` and `modules.json` then live there, so
every PC (or every admin on your team) sees the same toolbelt.

## Command line

Everything the app does also works without the GUI:

```powershell
cd $env:LOCALAPPDATA\M365Toolbelt
.\toolbelt.ps1                                # status of tools and modules
.\toolbelt.ps1 update                         # update all modules and tools
.\toolbelt.ps1 add https://github.com/owner/repo # add a tool
.\toolbelt.ps1 launch -Id intune-management   # start a tool
```

## Where things are

| What | Where |
|---|---|
| M365 Toolbelt | `%LOCALAPPDATA%\M365Toolbelt` |
| Your tool list and settings | `%LOCALAPPDATA%\M365Toolbelt\user` (or your sync folder) |
| Tools downloaded from GitHub | `%LOCALAPPDATA%\M365Toolbelt\tools` |
| Modules and Gallery scripts | your user's PowerShell folders, exactly like `Install-PSResource -Scope CurrentUser` |

## FAQ

**Is it safe?** M365 Toolbelt only downloads from GitHub and the PowerShell Gallery sources you add. Tools run with *your* permissions
in your tenant, so add only tools you trust and review their code.

**Execution policy?** Tools are started with `-ExecutionPolicy Bypass` for that process only. A policy enforced by Group Policy
(for example `AllSigned`) still wins.

**GitHub rate limit?** Anonymous GitHub API calls are limited to 60 per hour. With many GitHub tools set a `GITHUB_TOKEN`
environment variable.

**Windows PowerShell 5.1 only has the old PowerShellGet 1.0?** M365 Toolbelt sets up the modern
[PSResourceGet](https://learn.microsoft.com/powershell/gallery/powershellget/overview) for you automatically.

## Contributing

Know a tool every M365 / Intune admin should have? Add it to [`defaults/catalog.json`](defaults/catalog.json) and open a pull request.
Bugs and ideas: [issues](../../issues).

The catalog only points to the original projects. All credit goes to their authors.

## License

[MIT](LICENSE)

> M365 Toolbelt is a community project. It is not affiliated with, endorsed by or supported by Microsoft. Microsoft 365, Intune, Entra and Exchange are trademarks of Microsoft Corporation.
