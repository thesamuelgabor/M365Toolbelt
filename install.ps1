<#
.SYNOPSIS
    Installs M365 Toolbelt for the current user.

.DESCRIPTION
    1. Copies M365 Toolbelt to %LOCALAPPDATA%\M365Toolbelt (from this folder or from GitHub)
    2. Installs PowerShell 7 with winget if it is missing
    3. Installs the enabled PowerShell modules (defaults\modules.json)
    4. Installs the tools in your toolbelt (defaults\tools.json)
    5. Creates "M365 Toolbelt" shortcuts on the desktop and in the Start menu

    No admin rights needed - everything goes to your user profile (PowerShell 7 via winget may ask for elevation).
    Running it again is safe: it updates M365 Toolbelt and keeps your tool list and settings.

.EXAMPLE
    # from a downloaded / copied folder
    powershell -ExecutionPolicy Bypass -File .\install.ps1

.EXAMPLE
    # straight from GitHub
    irm https://thesamuelgabor.github.io/M365Toolbelt/install.ps1 | iex
#>
param(
    [string]$Repo = 'thesamuelgabor/M365Toolbelt',    # GitHub repo, used when not run from a local copy
    [string]$Ref = 'main',                            # branch or tag to install from GitHub
    [string]$InstallPath = (Join-Path $env:LOCALAPPDATA 'M365Toolbelt'),
    [switch]$SkipSetup                                # only copy files, do not install modules/tools
)

$previousEap = $ErrorActionPreference   # restored at the end (the script may run in your console via iex)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
if ($PSVersionTable.PSEdition -ne 'Core') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

Write-Host ''
Write-Host '   M365 Toolbelt installer' -ForegroundColor Cyan
Write-Host '   Your M365 and Intune admin tools, one click away' -ForegroundColor DarkGray
Write-Host ''

# 1. Source ------------------------------------------------------------------------
$tmp = $null
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'lib\M365Toolbelt.psm1'))) {
    $src = $PSScriptRoot
    Write-Host "Source: $src"
} else {
    if (-not $Repo) { throw "Not running from an M365 Toolbelt folder - pass -Repo 'owner/M365Toolbelt'." }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('tb_install_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory $tmp | Out-Null
    $zip = Join-Path $tmp 'tb.zip'
    Write-Host "Downloading github.com/$Repo ($Ref)..."
    Invoke-WebRequest -Uri "https://github.com/$Repo/archive/$Ref.zip" -OutFile $zip -UseBasicParsing
    Expand-Archive $zip (Join-Path $tmp 'x') -Force
    $src = (Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1).FullName
}

# 2. Copy app files (your data in user\ and tools\ is never touched) ---------------------
$srcFull = (Resolve-Path $src).Path.TrimEnd('\')
$dstFull = [IO.Path]::GetFullPath($InstallPath).TrimEnd('\')
if ($srcFull -ne $dstFull) {
    Write-Host "Installing to $dstFull"
    New-Item -ItemType Directory -Force $dstFull | Out-Null
    $skip = @('user', 'tools', '.git', '.github')
    foreach ($item in Get-ChildItem $srcFull -Force | Where-Object { $_.Name -notin $skip }) {
        Copy-Item $item.FullName -Destination $dstFull -Recurse -Force
    }
    Get-ChildItem $dstFull -Recurse -File | Where-Object { $_.FullName -notlike "$dstFull\tools\*" } | Unblock-File
} else {
    Write-Host "Running from the install folder $dstFull"
}
if ($tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }

# remember the repository for in-app updates
if ($Repo) {
    $settingsFile = Join-Path $dstFull 'user\settings.json'
    $s = if (Test-Path $settingsFile) { Get-Content $settingsFile -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
    $s | Add-Member -NotePropertyName repo -NotePropertyValue $Repo -Force
    New-Item -ItemType Directory -Force (Split-Path $settingsFile) | Out-Null
    $s | ConvertTo-Json | Set-Content $settingsFile -Encoding UTF8
}

# 3. Setup (PowerShell 7, modules, tools, shortcuts) - in a new process so the execution policy does not matter
$ps51 = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$toolbelt = Join-Path $dstFull 'toolbelt.ps1'
if ($SkipSetup) {
    & $ps51 -NoLogo -NoProfile -ExecutionPolicy Bypass -File $toolbelt shortcut
} else {
    & $ps51 -NoLogo -NoProfile -ExecutionPolicy Bypass -File $toolbelt setup
}

Write-Host ''
Write-Host 'M365 Toolbelt is ready. Start it from the desktop or the Start menu.' -ForegroundColor Green
$ErrorActionPreference = $previousEap
