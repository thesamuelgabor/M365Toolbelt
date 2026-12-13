#Requires -Version 5.1
<#
    M365 Toolbelt core module.
    Works in Windows PowerShell 5.1 and PowerShell 7. Used by the GUI (M365Toolbelt.ps1),
    the CLI (toolbelt.ps1) and the installer (install.ps1).
#>

$script:AppRoot = Split-Path $PSScriptRoot -Parent
$script:UA = 'M365Toolbelt'
$script:Pipe = [bool]$env:TOOLBELT_PIPE
if ($script:Pipe) { try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {} }

#region Output -------------------------------------------------------------------
# In a console, messages are colored and progress uses Write-Progress.
# When the GUI runs an operation it sets TOOLBELT_PIPE=1 and parses these lines:
#   @@L|<level>|<message>
#   @@P|<current>|<total>|<activity>|<status>

function Write-TbLog {
    param([string]$Message, [ValidateSet('info', 'ok', 'warn', 'error', 'step')][string]$Level = 'info')
    if ($script:Pipe) { [Console]::Out.WriteLine("@@L|$Level|$Message"); [Console]::Out.Flush(); return }
    $color = @{ info = 'Gray'; ok = 'Green'; warn = 'Yellow'; error = 'Red'; step = 'Cyan' }[$Level]
    Write-Host $Message -ForegroundColor $color
}

function Write-TbProgress {
    param([int]$Current, [int]$Total, [string]$Activity, [string]$Status)
    if ($script:Pipe) { [Console]::Out.WriteLine("@@P|$Current|$Total|$Activity|$Status"); [Console]::Out.Flush(); return }
    if ($Total -le 0 -and $Current -lt 0) { Write-Progress -Activity $Activity -Completed; return }
    if ($Total -le 0) { Write-Progress -Activity $Activity -Status $Status; return }
    $pct = [Math]::Min(100, [int](100 * $Current / $Total))
    Write-Progress -Activity $Activity -Status "[$Current/$Total] $Status" -PercentComplete $pct
}

function Receive-TbChildLine {
    # Relays protocol lines coming from a child PowerShell process. Returns @@R result lines.
    param([string]$Line)
    if ($Line -match '^@@L\|(\w+)\|(.*)$') { Write-TbLog $Matches[2] $Matches[1] }
    elseif ($Line -match '^@@P\|(-?\d+)\|(\d+)\|([^|]*)\|(.*)$') { Write-TbProgress ([int]$Matches[1]) ([int]$Matches[2]) $Matches[3] $Matches[4] }
    elseif ($Line -match '^@@R\|') { return $Line }
    elseif ($Line.Trim()) { Write-TbLog $Line 'info' }
}

#endregion

#region Paths, settings, JSON -----------------------------------------------------

function Get-TbPaths {
    $data = if ($env:TOOLBELT_HOME) { $env:TOOLBELT_HOME } else { $script:AppRoot }
    $user = Join-Path $data 'user'
    $config = $user
    $settingsFile = Join-Path $user 'settings.json'
    if (Test-Path $settingsFile) {
        try {
            $s = Get-Content $settingsFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($s.configDir) { $config = [Environment]::ExpandEnvironmentVariables($s.configDir) }
        } catch {}
    }
    [pscustomobject]@{
        App      = $script:AppRoot
        Data     = $data
        User     = $user
        Config   = $config
        Tools    = Join-Path $data 'tools'
        State    = Join-Path $user 'state.json'
        Settings = $settingsFile
        Defaults = Join-Path $script:AppRoot 'defaults'
        Assets   = Join-Path $script:AppRoot 'assets'
    }
}

function Read-TbJson([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $raw = Get-Content $Path -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) { return }
    $o = $raw | ConvertFrom-Json
    foreach ($x in $o) { $x }   # PS 5.1 returns a JSON array as one object - unroll it
}

function Write-TbJson([string]$Path, $Object) {
    $dir = Split-Path $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    ConvertTo-Json -InputObject $Object -Depth 10 | Set-Content -Path $Path -Encoding UTF8
}

function Get-TbProp($Object, [string]$Name, $Default = $null) {
    if ($null -ne $Object -and $Object.PSObject.Properties[$Name] -and $null -ne $Object.$Name -and "$($Object.$Name)" -ne '') { return $Object.$Name }
    return $Default
}

function Initialize-TbConfig {
    # Copies default tools.json / modules.json to the user config folder on first run.
    $p = Get-TbPaths
    foreach ($f in 'tools.json', 'modules.json') {
        $target = Join-Path $p.Config $f
        $src = Join-Path $p.Defaults $f
        if (-not (Test-Path $target) -and (Test-Path $src)) {
            New-Item -ItemType Directory -Force $p.Config | Out-Null
            Copy-Item $src $target
        }
    }
}

function Get-TbAppInfo {
    $info = Read-TbJson (Join-Path $script:AppRoot 'app.json')
    $s = Get-TbSettings
    $repo = if ($s.repo) { $s.repo } else { Get-TbProp $info 'repo' '' }
    [pscustomobject]@{ Name = 'M365 Toolbelt'; Version = [string](Get-TbProp $info 'version' '0.0.0'); Repo = [string]$repo }
}

function Get-TbSettings {
    $defaults = [ordered]@{ theme = 'light'; accent = 'cyan'; configDir = ''; repo = '' }
    $file = (Get-TbPaths).Settings
    $o = Read-TbJson $file
    if ($o) { foreach ($prop in $o.PSObject.Properties) { $defaults[$prop.Name] = $prop.Value } }
    return [pscustomobject]$defaults
}

function Set-TbSetting([string]$Name, $Value) {
    $s = Get-TbSettings
    $s | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
    Write-TbJson (Get-TbPaths).Settings $s
}

function Get-TbTools   { Initialize-TbConfig; Read-TbJson (Join-Path (Get-TbPaths).Config 'tools.json') }
function Get-TbModules { Initialize-TbConfig; Read-TbJson (Join-Path (Get-TbPaths).Config 'modules.json') }
function Get-TbCatalog { Read-TbJson (Join-Path (Get-TbPaths).Defaults 'catalog.json') }
function Save-TbTools($Tools)     { Write-TbJson (Join-Path (Get-TbPaths).Config 'tools.json') @($Tools) }
function Save-TbModules($Modules) { Write-TbJson (Join-Path (Get-TbPaths).Config 'modules.json') @($Modules) }

function Get-TbState {
    $h = @{}
    $o = Read-TbJson (Get-TbPaths).State
    if ($o) { foreach ($prop in $o.PSObject.Properties) { $h[$prop.Name] = $prop.Value } }
    return $h
}

function Set-TbToolState([string]$Id, [string]$Version, [string]$Path) {
    $s = Get-TbState
    if ($Version) { $s[$Id] = [pscustomobject]@{ version = $Version; path = $Path; updated = (Get-Date).ToString('s') } }
    else { $s.Remove($Id) }
    Write-TbJson (Get-TbPaths).State $s
}

#endregion

#region Hosts and helpers ---------------------------------------------------------

function Initialize-TbNetwork {
    if ($PSVersionTable.PSEdition -ne 'Core') {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
}

function Get-TbHostPath([string]$HostName) {
    if ($HostName -eq 'pwsh') {
        $c = Get-Command pwsh.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($c) { return $c.Path }
        foreach ($p in @("$env:ProgramFiles\PowerShell\7\pwsh.exe", "$env:LOCALAPPDATA\Microsoft\WindowsApps\pwsh.exe")) {
            if (Test-Path $p) { return $p }
        }
        return $null
    }
    return (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
}

function Get-TbHostLabel([string]$HostName) { if ($HostName -eq 'pwsh') { 'PowerShell 7' } else { 'Windows PowerShell 5.1' } }

function ConvertTo-TbEncoded([string]$Command) { [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command)) }

function Compare-TbVersion([string]$Installed, [string]$Latest) {
    # $true when Installed >= Latest
    if (-not $Installed) { return $false }
    if (-not $Latest) { return $true }
    $a = $null; $b = $null
    if ([version]::TryParse(($Installed -replace '^v', '' -replace '-.*$', ''), [ref]$a) -and
        [version]::TryParse(($Latest -replace '^v', '' -replace '-.*$', ''), [ref]$b)) { return $a -ge $b }
    return $Installed -eq $Latest
}

function Invoke-TbInHost {
    # Runs a script in powershell.exe or pwsh.exe. Streams protocol lines; returns @@R lines.
    param([string]$HostName, [string]$Script, [switch]$Capture)
    $exe = Get-TbHostPath $HostName
    if (-not $exe) { throw "$(Get-TbHostLabel $HostName) is not installed." }
    $enc = ConvertTo-TbEncoded $Script
    if ($Capture) { return (& $exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $enc 2>$null) }
    $results = New-Object System.Collections.ArrayList
    & $exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $enc 2>&1 | ForEach-Object {
        $r = Receive-TbChildLine ([string]$_)
        if ($r) { [void]$results.Add($r) }
    }
    return $results
}

#endregion

#region Online sources (GitHub, PowerShell Gallery) ------------------------------------

function Invoke-TbGitHubApi([string]$Path) {
    Initialize-TbNetwork
    $headers = @{ 'User-Agent' = $script:UA; 'Accept' = 'application/vnd.github+json' }
    if ($env:GITHUB_TOKEN) { $headers['Authorization'] = "Bearer $env:GITHUB_TOKEN" }
    Invoke-RestMethod -Uri "https://api.github.com/$Path" -Headers $headers -UseBasicParsing -ErrorAction Stop
}

function Get-TbGalleryPackage([string]$Name) {
    # PowerShell Gallery OData API - no PowerShellGet or NuGet provider needed.
    Initialize-TbNetwork
    $uri = "https://www.powershellgallery.com/api/v2/Packages()?`$filter=Id eq '$Name' and IsLatestVersion"
    $r = Invoke-RestMethod -Uri $uri -UseBasicParsing -ErrorAction Stop
    foreach ($e in $r) { if ($e.properties.Id -eq $Name) { return $e } }
    return $null
}

function Get-TbGalleryLatest([string]$Name) {
    Initialize-TbNetwork
    $uri = "https://www.powershellgallery.com/api/v2/Packages()?`$filter=Id eq '$Name' and IsLatestVersion&`$select=Id,Version"
    $r = Invoke-RestMethod -Uri $uri -UseBasicParsing -ErrorAction Stop
    foreach ($e in $r) { if ($e.properties.Id -eq $Name) { return [string]$e.properties.Version } }
    throw "Package '$Name' was not found in the PowerShell Gallery."
}

function ConvertFrom-TbGitHubUrl([string]$Url) {
    if ($Url -match 'github\.com[/:]([^/\s]+)/([^/#?\s]+)') { return "$($Matches[1])/$($Matches[2] -replace '\.git$','')" }
    if ($Url -match '^[\w.-]+/[\w.-]+$') { return $Url }
    return $null
}

function Get-TbLatest($Tool) {
    $src = Get-TbProp $Tool 'source'
    $type = Get-TbProp $src 'type' 'none'
    switch ($type) {
        'github' {
            $repo = $src.repo
            $mode = Get-TbProp $src 'mode' 'auto'
            if ($mode -in 'auto', 'release') {
                try {
                    $rel = Invoke-TbGitHubApi "repos/$repo/releases/latest"
                    return [pscustomobject]@{ Version = [string]$rel.tag_name; Url = "https://github.com/$repo/archive/refs/tags/$($rel.tag_name).zip" }
                } catch {
                    $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
                    if ($mode -eq 'release' -or $code -ne 404) { throw }
                }
            }
            $branch = Get-TbProp $src 'branch'
            if (-not $branch) { $branch = (Invoke-TbGitHubApi "repos/$repo").default_branch }
            $c = Invoke-TbGitHubApi "repos/$repo/commits/$branch"
            return [pscustomobject]@{ Version = $c.sha.Substring(0, 7); Url = "https://github.com/$repo/archive/$($c.sha).zip" }
        }
        { $_ -in 'psgallery-script', 'psgallery-module' } {
            return [pscustomobject]@{ Version = (Get-TbGalleryLatest $src.name); Url = $null }
        }
        default { return [pscustomobject]@{ Version = $null; Url = $null } }
    }
}

#endregion

#region Package installer (runs inside the target PowerShell) ---------------------------

$script:PackageInstallerScript = @'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
function Send-Log($lvl, $msg) { [Console]::Out.WriteLine("@@L|$lvl|$msg"); [Console]::Out.Flush() }
function Send-Progress($i, $n, $act, $st) { [Console]::Out.WriteLine("@@P|$i|$n|$act|$st"); [Console]::Out.Flush() }
function Send-Result($name, $ver, $path) { [Console]::Out.WriteLine("@@R|$name|$ver|$path"); [Console]::Out.Flush() }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$items = @(@('__ITEMS__' | ConvertFrom-Json) | ForEach-Object { $_ })
$force = [bool]__FORCE__
$hostLabel = if ($PSVersionTable.PSEdition -eq 'Core') { 'PowerShell 7' } else { 'Windows PowerShell 5.1' }
$activity = "Installing packages ($hostLabel)"

$useRG = [bool](Get-Module -ListAvailable -Name Microsoft.PowerShell.PSResourceGet)
if (-not $useRG -and $PSVersionTable.PSEdition -ne 'Core') {
    # Windows PowerShell 5.1 ships the outdated PowerShellGet 1.0. Bootstrap PSResourceGet straight from the
    # PowerShell Gallery (it is just a zip) - no NuGet provider, no prompts.
    try {
        Send-Progress 0 0 $activity 'Setting up PSResourceGet for Windows PowerShell...'
        $id = 'Microsoft.PowerShell.PSResourceGet'
        $q = Invoke-RestMethod "https://www.powershellgallery.com/api/v2/Packages()?`$filter=Id eq '$id' and IsLatestVersion&`$select=Id,Version" -UseBasicParsing
        $ver = [string](@($q) | Where-Object { $_.properties.Id -eq $id } | Select-Object -First 1).properties.Version
        $modRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'WindowsPowerShell\Modules'
        $dest = Join-Path $modRoot "$id\$ver"
        $tmpZip = Join-Path ([IO.Path]::GetTempPath()) "$id.$ver.zip"
        Invoke-WebRequest "https://www.powershellgallery.com/api/v2/package/$id/$ver" -OutFile $tmpZip -UseBasicParsing
        New-Item -ItemType Directory -Force $dest | Out-Null
        Expand-Archive $tmpZip $dest -Force
        Remove-Item $tmpZip -Force
        Get-ChildItem $dest -Force | Where-Object { $_.Name -in '_rels', 'package', '[Content_Types].xml' -or $_.Extension -eq '.nuspec' } | Remove-Item -Recurse -Force
        Get-ChildItem $dest -Recurse -File | Unblock-File
        Send-Log ok "  PSResourceGet $ver installed for Windows PowerShell"
        $useRG = $true
    } catch { Send-Log warn "  Could not set up PSResourceGet, falling back to PowerShellGet: $($_.Exception.Message)" }
}
if ($useRG) {
    Import-Module Microsoft.PowerShell.PSResourceGet
} else {
    Send-Progress 0 0 $activity 'Preparing PowerShellGet...'
    $nuget = Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue | Where-Object { $_.Version -ge [version]'2.8.5.201' }
    if (-not $nuget) { Send-Log info 'Installing NuGet package provider...'; Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null }
    if ((Get-PSRepository -Name PSGallery).InstallationPolicy -ne 'Trusted') { Set-PSRepository -Name PSGallery -InstallationPolicy Trusted }
}

function Find-Pkg($name, $type) {
    if ($useRG) { return Find-PSResource -Name $name -Repository PSGallery -ErrorAction Stop | Select-Object -First 1 }
    if ($type -eq 'Script') { return Find-Script -Name $name -Repository PSGallery -ErrorAction Stop }
    return Find-Module -Name $name -Repository PSGallery -ErrorAction Stop
}

# 1. Resolve: each package plus its direct dependencies -> one ordered plan
$plan = New-Object System.Collections.ArrayList
$seen = @{}
$i = 0
foreach ($it in $items) {
    $i++
    Send-Progress $i $items.Count $activity "Resolving $($it.name)..."
    try { $pkg = Find-Pkg $it.name $it.type }
    catch { Send-Log error "$($it.name): not found in the PowerShell Gallery ($($_.Exception.Message))"; continue }
    $deps = @(foreach ($d in @($pkg.Dependencies)) {
        if (-not $d) { continue }
        if ($d -is [hashtable]) {
            $dv = if ($d['RequiredVersion']) { $d['RequiredVersion'] } else { $d['MinimumVersion'] }
            [pscustomobject]@{ name = $d['Name']; version = [string]$dv }
        } else {
            $dv = $null; try { $dv = [string]$d.VersionRange.MinVersion } catch {}
            [pscustomobject]@{ name = $d.Name; version = $dv }
        }
    })
    $deps = @($deps | Where-Object { $_.name } | Sort-Object { if ($_.name -like '*.Authentication') { 0 } else { 1 } })
    foreach ($d in $deps) {
        if (-not $seen.ContainsKey($d.name)) { $seen[$d.name] = 1; [void]$plan.Add([pscustomobject]@{ name = $d.name; type = 'Module'; version = $d.version; dep = $true }) }
    }
    if (-not $seen.ContainsKey($it.name)) {
        $seen[$it.name] = 1
        [void]$plan.Add([pscustomobject]@{ name = $it.name; type = $it.type; version = [string]$pkg.Version; dep = $false })
    }
}

# 2. What is installed already (one scan for all modules)
$modNames = @($plan | Where-Object { $_.type -ne 'Script' } | ForEach-Object { $_.name })
$local = @{}
if ($modNames) {
    Get-Module -ListAvailable -Name $modNames -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not $local.ContainsKey($_.Name) -or $_.Version -gt $local[$_.Name]) { $local[$_.Name] = $_.Version }
    }
}
function Get-ScriptInfo($name) {
    try {
        if ($useRG) { return Get-InstalledPSResource -Name $name -ErrorAction Stop | Sort-Object Version -Descending | Select-Object -First 1 }
        return Get-InstalledScript -Name $name -ErrorAction Stop
    } catch { return $null }
}

# 3. Install
$n = $plan.Count; $i = 0
foreach ($p in $plan) {
    $i++
    $label = if ($p.dep) { "$($p.name) (dependency)" } else { $p.name }
    Send-Progress $i $n $activity $label
    try {
        if ($p.type -eq 'Script') {
            $cur = Get-ScriptInfo $p.name
            $curVer = if ($cur) { [string]$cur.Version } else { $null }
        } else {
            $curVer = if ($local.ContainsKey($p.name)) { [string]$local[$p.name] } else { $null }
        }
        $ok = $false
        if ($curVer -and -not $force) {
            if (-not $p.version) { $ok = $p.dep }
            else {
                try { $ok = [version]($curVer -replace '-.*$', '') -ge [version]($p.version -replace '-.*$', '') } catch { $ok = $false }
            }
        }
        if ($ok) {
            Send-Log ok "  $($p.name) $curVer is up to date"
        } elseif ($curVer -and $p.version -and ([version]($curVer -replace '-.*$', '') -ge [version]($p.version -replace '-.*$', '')) -and -not $force) {
            Send-Log ok "  $($p.name) $curVer is up to date"
        } else {
            $from = if ($curVer) { "$curVer -> " } else { '' }
            Send-Log step "  Installing $($p.name) $from$($p.version)"
            if ($useRG) {
                $prm = @{ Name = $p.name; Scope = 'CurrentUser'; Repository = 'PSGallery'; TrustRepository = $true; ErrorAction = 'Stop' }
                $cmd = Get-Command Install-PSResource
                if ($cmd.Parameters.ContainsKey('AcceptLicense')) { $prm.AcceptLicense = $true }
                if ($cmd.Parameters.ContainsKey('Quiet')) { $prm.Quiet = $true }
                if ($force -or $curVer) { $prm.Reinstall = $true }
                Install-PSResource @prm 3>$null
            } elseif ($p.type -eq 'Script') {
                $prm = @{ Name = $p.name; Scope = 'CurrentUser'; Repository = 'PSGallery'; Force = $true; ErrorAction = 'Stop' }
                if ((Get-Command Install-Script).Parameters.ContainsKey('NoPathUpdate')) { $prm.NoPathUpdate = $true }
                Install-Script @prm
            } else {
                $prm = @{ Name = $p.name; Scope = 'CurrentUser'; Repository = 'PSGallery'; Force = $true; AllowClobber = $true; ErrorAction = 'Stop' }
                if ((Get-Command Install-Module).Parameters.ContainsKey('AcceptLicense')) { $prm.AcceptLicense = $true }
                Install-Module @prm
            }
            Send-Log ok "  $($p.name) installed"
        }
        if (-not $p.dep) {
            $path = ''
            $ver = $p.version
            if ($p.type -eq 'Script') {
                $si = Get-ScriptInfo $p.name
                if ($si) { $path = Join-Path $si.InstalledLocation "$($p.name).ps1"; $ver = [string]$si.Version }
            }
            Send-Result $p.name $ver $path
        }
    } catch {
        Send-Log error "  $($p.name): $($_.Exception.Message)"
    }
}
Send-Progress -1 0 $activity 'Done'
'@

function Install-TbPackages {
    <#
      Installs PowerShell Gallery modules/scripts into a given host with progress.
      $Items: objects with name + type ('Module' or 'Script').
      Returns hashtable name -> @{ Version; Path }.
    #>
    param([Parameter(Mandatory)][string]$HostName, [Parameter(Mandatory)]$Items, [switch]$Force)
    $result = @{}
    $Items = @($Items)
    if (-not $Items) { return $result }
    if (-not (Get-TbHostPath $HostName)) {
        Write-TbLog "$(Get-TbHostLabel $HostName) is not installed - skipping: $(($Items | ForEach-Object { $_.name }) -join ', ')" 'warn'
        return $result
    }
    $json = (ConvertTo-Json -InputObject @($Items | ForEach-Object { [pscustomobject]@{ name = $_.name; type = $_.type } }) -Compress) -replace "'", "''"
    $script = $script:PackageInstallerScript.Replace('__ITEMS__', $json).Replace('__FORCE__', $(if ($Force) { '$true' } else { '$false' }))
    foreach ($line in Invoke-TbInHost -HostName $HostName -Script $script) {
        $parts = $line -split '\|'
        if ($parts.Count -ge 4) { $result[$parts[1]] = [pscustomobject]@{ Version = $parts[2]; Path = ($parts[3..($parts.Count - 1)] -join '|') } }
    }
    return $result
}

#endregion

#region Tools ------------------------------------------------------------------------

function Get-TbToolType($Tool) { Get-TbProp (Get-TbProp $Tool 'source') 'type' 'none' }

function Get-TbToolStatus {
    param([switch]$Offline)
    $state = Get-TbState
    $paths = Get-TbPaths
    foreach ($t in Get-TbTools) {
        $type = Get-TbToolType $t
        $cur = $state[$t.id]
        $installed = if ($cur) { [string]$cur.version } else { $null }
        $present = switch ($type) {
            'github'           { Test-Path (Join-Path $paths.Tools $t.id) }
            'psgallery-script' { [bool]($cur -and $cur.path -and (Test-Path $cur.path)) }
            'psgallery-module' { [bool]$cur }
            default            { $true }
        }
        if (-not $present) { $installed = $null }
        $latest = $null; $status = ''
        if ($type -eq 'none') { $status = 'command' }
        elseif (-not $present) { $status = 'not installed' }
        if (-not $Offline -and $type -ne 'none') {
            try { $latest = (Get-TbLatest $t).Version } catch { if (-not $status) { $status = 'check failed' } }
        }
        if (-not $status) {
            if (-not $latest) { $status = 'installed' }
            elseif (Compare-TbVersion $installed $latest) { $status = 'up to date' }
            else { $status = 'update available' }
        }
        [pscustomobject]@{
            Id          = [string]$t.id
            Name        = [string]$t.name
            Category    = [string](Get-TbProp $t 'category' 'Other')
            Host        = [string](Get-TbProp $t 'host' 'powershell')
            Source      = [string]$type
            Installed   = [string]$installed
            Latest      = [string]$latest
            Status      = $status
            Description = [string](Get-TbProp $t 'description' '')
        }
    }
}

function Install-TbTool {
    param([Parameter(Mandatory)]$Tool, [switch]$Force, [int]$Index = 1, [int]$Count = 1)
    $type = Get-TbToolType $Tool
    $hostName = Get-TbProp $Tool 'host' 'powershell'
    $activity = "Installing tools"
    Write-TbProgress $Index $Count $activity $Tool.name
    Write-TbLog "$($Tool.name)" 'step'

    # Modules the tool needs (e.g. MgGraphCommunity, Microsoft.Graph.Authentication)
    $req = @(Get-TbProp $Tool 'requires' @())
    if ($req) {
        Write-TbLog "  Required modules: $($req -join ', ')" 'info'
        [void](Install-TbPackages -HostName $hostName -Items ($req | ForEach-Object { [pscustomobject]@{ name = $_; type = 'Module' } }))
        Write-TbProgress $Index $Count $activity $Tool.name
    }
    if ($type -eq 'none') { Write-TbLog '  Nothing to download (command)' 'info'; return }

    $paths = Get-TbPaths
    $cur = (Get-TbState)[$Tool.id]
    $latest = Get-TbLatest $Tool

    switch ($type) {
        'github' {
            $dest = Join-Path $paths.Tools $Tool.id
            if (-not $Force -and $cur -and (Test-Path $dest) -and (Compare-TbVersion ([string]$cur.version) $latest.Version)) {
                Write-TbLog "  Up to date ($($latest.Version))" 'ok'; return
            }
            $from = if ($cur) { "$($cur.version) -> " } else { '' }
            Write-TbLog "  Downloading $from$($latest.Version)" 'step'
            Initialize-TbNetwork
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ('tb_' + [guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory $tmp | Out-Null
            try {
                $zip = Join-Path $tmp 'pkg.zip'
                $ex = Join-Path $tmp 'x'
                $ProgressPreference = 'SilentlyContinue'
                Invoke-WebRequest -Uri $latest.Url -OutFile $zip -UseBasicParsing -Headers @{ 'User-Agent' = $script:UA } -ErrorAction Stop
                Expand-Archive -Path $zip -DestinationPath $ex -Force
                $content = $ex
                $inner = @(Get-ChildItem $ex)
                if ($inner.Count -eq 1 -and $inner[0].PSIsContainer) { $content = $inner[0].FullName }
                if (Test-Path $dest) {
                    try { Remove-Item $dest -Recurse -Force -ErrorAction Stop }
                    catch { throw "Cannot replace $dest - is the tool running? Close it and try again." }
                }
                New-Item -ItemType Directory -Force $dest | Out-Null
                Copy-Item -Path (Join-Path $content '*') -Destination $dest -Recurse -Force
                Get-ChildItem $dest -Recurse -File | Unblock-File
                Set-TbToolState $Tool.id $latest.Version $dest
                Write-TbLog "  Installed $($latest.Version)" 'ok'
            } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
        { $_ -in 'psgallery-script', 'psgallery-module' } {
            $pkgType = if ($type -eq 'psgallery-script') { 'Script' } else { 'Module' }
            $stillThere = ($type -eq 'psgallery-module') -or ($cur -and $cur.path -and (Test-Path $cur.path))
            if (-not $Force -and $cur -and $stillThere -and (Compare-TbVersion ([string]$cur.version) $latest.Version)) {
                Write-TbLog "  Up to date ($($latest.Version))" 'ok'; return
            }
            $r = Install-TbPackages -HostName $hostName -Items @([pscustomobject]@{ name = $Tool.source.name; type = $pkgType }) -Force:$Force
            $info = $r[$Tool.source.name]
            if (-not $info) { throw "Installation of $($Tool.source.name) failed." }
            Set-TbToolState $Tool.id $info.Version $info.Path
        }
    }
}

function Update-TbTools {
    param([string[]]$Id, [switch]$Force)
    $tools = @(Get-TbTools)
    if ($Id) { $tools = @($tools | Where-Object { $_.id -in $Id }) }
    $i = 0; $errors = 0
    foreach ($t in $tools) {
        $i++
        try { Install-TbTool -Tool $t -Force:$Force -Index $i -Count $tools.Count }
        catch { $errors++; Write-TbLog "  $($t.name): $($_.Exception.Message)" 'error' }
    }
    Write-TbProgress -1 0 'Installing tools' 'Done'
    return $errors
}

function Remove-TbTool([string]$Id) {
    Save-TbTools @(Get-TbTools | Where-Object { $_.id -ne $Id })
    Set-TbToolState $Id $null
    $dir = Join-Path (Get-TbPaths).Tools $Id
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue }
}

function New-TbToolId([string]$Name) {
    $base = ($Name.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $base) { $base = 'tool' }
    $ids = @(Get-TbTools | ForEach-Object { $_.id })
    $id = $base; $n = 2
    while ($ids -contains $id) { $id = "$base-$n"; $n++ }
    return $id
}

function Add-TbTool {
    # Adds a tool definition (object with the tools.json schema). Generates an id if missing.
    param([Parameter(Mandatory)]$Tool)
    $tools = @(Get-TbTools)
    if (-not (Get-TbProp $Tool 'id')) { $Tool | Add-Member -NotePropertyName id -NotePropertyValue (New-TbToolId $Tool.name) -Force }
    elseif ($tools | Where-Object { $_.id -eq $Tool.id }) { throw "'$($Tool.name)' is already in your toolbelt." }
    Save-TbTools (@($tools) + $Tool)
    return $Tool
}

function Resolve-TbToolSource {
    <#
      Turns whatever the user pasted into a tool definition proposal:
        - GitHub URL or owner/repo
        - PowerShell Gallery URL (powershellgallery.com/packages/Name) or a plain package name
    #>
    param([Parameter(Mandatory)][string]$InputText)
    $text = $InputText.Trim()

    $repo = $null
    if ($text -match 'github\.com' -or $text -match '^[\w.-]+/[\w.-]+$') { $repo = ConvertFrom-TbGitHubUrl $text }
    if ($repo) {
        $info = Invoke-TbGitHubApi "repos/$repo"
        $files = @(foreach ($i in (Invoke-TbGitHubApi "repos/$repo/contents/")) { if ($i.type -eq 'file') { $i.name } })
        $scripts = @($files | Where-Object { $_ -match '\.ps1$' })
        $repoName = $repo.Split('/')[1]
        $launch = $scripts | Where-Object { $_ -match '^Start' } | Select-Object -First 1
        if (-not $launch) { $launch = $scripts | Where-Object { $_ -eq "$repoName.ps1" } | Select-Object -First 1 }
        if (-not $launch -and $scripts.Count -ge 1) { $launch = $scripts[0] }
        $hostName = 'powershell'
        if ($launch) {
            try {
                Initialize-TbNetwork
                $raw = (Invoke-WebRequest "https://raw.githubusercontent.com/$repo/$($info.default_branch)/$launch" -UseBasicParsing -Headers @{ 'User-Agent' = $script:UA }).Content
                $reqPattern = '(?im)^\s*#' + 'requires\s+-(version\s+7|psedition\s+core)'
                if ($raw -match $reqPattern) { $hostName = 'pwsh' }
            } catch {}
        }
        $ico = $files | Where-Object { $_ -match '\.ico$' } | Select-Object -First 1
        return [pscustomobject]@{
            name        = $repoName -replace '[-_]', ' '
            category    = 'Other'
            description = [string]$info.description
            host        = $hostName
            icon        = 'script'
            iconFile    = $ico
            url         = "https://github.com/$repo"
            source      = [pscustomobject]@{ type = 'github'; repo = $repo }
            launch      = [pscustomobject]@{ file = $launch }
            candidates  = $scripts
        }
    }

    $name = $text
    if ($text -match 'powershellgallery\.com/packages/([^/\s?#]+)') { $name = $Matches[1] }
    if ($name -notmatch '^[\w.-]+$') { throw "Paste a GitHub URL (https://github.com/owner/repo), a PowerShell Gallery URL or a package name." }
    $pkg = Get-TbGalleryPackage $name
    if (-not $pkg) { throw "'$name' was not found on GitHub or in the PowerShell Gallery." }
    $p = $pkg.properties
    $tags = " $($p.Tags) "
    $isScript = $tags -match ' PSScript '
    $hostName = if ($tags -match 'PSEdition_Desktop') { 'powershell' } else { 'pwsh' }
    if ($tags -match 'PSEdition_Core') { $hostName = 'pwsh' }
    $commands = @([regex]::Matches($tags, 'PSCommand_([\w-]+)') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
    $cmd = $commands | Where-Object { $_ -eq $p.Id } | Select-Object -First 1
    if (-not $cmd) { $cmd = $commands | Where-Object { $_ -match '^(Start|Invoke|Show)-' } | Select-Object -First 1 }
    if (-not $cmd -and $commands) { $cmd = $commands[0] }
    $projectUrl = if ($p.ProjectUrl -is [string]) { $p.ProjectUrl } else { "https://www.powershellgallery.com/packages/$($p.Id)" }
    $desc = [string]$p.Description
    if ($desc.Length -gt 200) { $desc = $desc.Substring(0, 197) + '...' }
    return [pscustomobject]@{
        name        = [string]$p.Id
        category    = 'Other'
        description = $desc
        host        = $hostName
        icon        = 'script'
        url         = $projectUrl
        source      = [pscustomobject]@{ type = $(if ($isScript) { 'psgallery-script' } else { 'psgallery-module' }); name = [string]$p.Id }
        launch      = $(if ($isScript) { [pscustomobject]@{ file = "$($p.Id).ps1" } } else { [pscustomobject]@{ command = $cmd; noExit = $true } })
        candidates  = $commands
    }
}

function Start-TbTool {
    param([Parameter(Mandatory)]$Tool)
    $paths = Get-TbPaths
    $type = Get-TbToolType $Tool
    $hostName = Get-TbProp $Tool 'host' 'powershell'
    $hostExe = Get-TbHostPath $hostName
    if (-not $hostExe) { throw 'PowerShell 7 is not installed. Run the installer again or: winget install Microsoft.PowerShell' }

    $launch = Get-TbProp $Tool 'launch'
    $file = Get-TbProp $launch 'file'
    $cmd = Get-TbProp $launch 'command'
    $argStr = Get-TbProp $launch 'arguments' ''
    $noExit = [bool](Get-TbProp $launch 'noExit' $false)
    $cur = (Get-TbState)[$Tool.id]

    $workDir = [Environment]::GetFolderPath('UserProfile')
    $fullFile = $null
    switch ($type) {
        'github' {
            $dir = Join-Path $paths.Tools $Tool.id
            if (-not (Test-Path $dir)) { throw "$($Tool.name) is not installed yet. Click Install first." }
            $workDir = $dir
            if ($file) { $fullFile = Join-Path $dir $file }
        }
        'psgallery-script' {
            if (-not ($cur -and $cur.path -and (Test-Path $cur.path))) { throw "$($Tool.name) is not installed yet. Click Install first." }
            $fullFile = $cur.path
            $workDir = Split-Path $cur.path
        }
        'psgallery-module' {
            if (-not $cur) { throw "$($Tool.name) is not installed yet. Click Install first." }
        }
    }

    $q = { param($s) "'" + ($s -replace "'", "''") + "'" }
    $lines = @(
        "`$host.UI.RawUI.WindowTitle = $(& $q $Tool.name)"
        "Set-Location -LiteralPath $(& $q $workDir)"
    )
    if ($fullFile) {
        if (-not (Test-Path $fullFile)) { throw "File not found: $fullFile" }
        $lines += "& $(& $q $fullFile) $argStr"
    } elseif ($cmd) {
        $lines += "$cmd $argStr"
    } else { throw "$($Tool.name) has neither launch.file nor launch.command." }

    $body = $lines -join "`n"
    $wrapped = "try {`n$body`n} catch { Write-Host `$_ -ForegroundColor Red; Read-Host 'Press Enter to close' }"

    $argList = @('-NoLogo', '-ExecutionPolicy', 'Bypass', '-STA')
    if (-not [bool](Get-TbProp $Tool 'useProfile' $false)) { $argList += '-NoProfile' }
    if ($noExit) { $argList += '-NoExit' }
    $argList += @('-EncodedCommand', (ConvertTo-TbEncoded $wrapped))
    Start-Process -FilePath $hostExe -ArgumentList $argList -WorkingDirectory $workDir | Out-Null
}

function Get-TbToolFolder($Tool) {
    $type = Get-TbToolType $Tool
    $cur = (Get-TbState)[$Tool.id]
    if ($type -eq 'github') { return Join-Path (Get-TbPaths).Tools $Tool.id }
    if ($type -eq 'psgallery-script' -and $cur -and $cur.path) { return Split-Path $cur.path }
    return $null
}

#endregion

#region Modules ---------------------------------------------------------------------

function Get-TbModuleHosts($Module) {
    $h = Get-TbProp $Module 'host' 'pwsh'
    if ($h -eq 'both') { return @('powershell', 'pwsh') }
    return @($h)
}

function Get-TbModuleStatus {
    param([switch]$Offline)
    $mods = @(Get-TbModules)
    $installed = @{}
    foreach ($h in @('powershell', 'pwsh')) {
        $names = @($mods | Where-Object { (Get-TbModuleHosts $_) -contains $h } | ForEach-Object { $_.name })
        if (-not $names -or -not (Get-TbHostPath $h)) { continue }
        $list = ($names | ForEach-Object { "'$_'" }) -join ','
        $s = "Get-Module -ListAvailable -Name $list -ErrorAction SilentlyContinue | Group-Object Name | ForEach-Object { '{0}|{1}' -f `$_.Name, (`$_.Group | Sort-Object Version -Descending | Select-Object -First 1).Version }"
        foreach ($line in @(Invoke-TbInHost -HostName $h -Script $s -Capture)) {
            if ("$line" -match '^(.+)\|(.+)$') { $installed["$h|$($Matches[1])"] = $Matches[2] }
        }
    }
    foreach ($m in $mods) {
        $latest = $null
        if (-not $Offline) { try { $latest = Get-TbGalleryLatest $m.name } catch {} }
        foreach ($h in Get-TbModuleHosts $m) {
            $inst = $installed["$h|$($m.name)"]
            $enabled = [bool](Get-TbProp $m 'enabled' $true)
            $status =
                if (-not (Get-TbHostPath $h)) { 'PowerShell 7 missing' }
                elseif (-not $inst) { if ($enabled) { 'not installed' } else { 'off' } }
                elseif (-not $latest) { 'installed' }
                elseif (Compare-TbVersion $inst $latest) { 'up to date' }
                else { 'update available' }
            [pscustomobject]@{
                Name = [string]$m.name; Host = $h; Enabled = $enabled
                Installed = [string]$inst; Latest = [string]$latest; Status = $status
                Description = [string](Get-TbProp $m 'description' '')
            }
        }
    }
}

function Install-TbModules {
    param([string[]]$Name, [switch]$IncludeDisabled, [switch]$Force)
    $mods = @(Get-TbModules)
    if ($Name) { $mods = @($mods | Where-Object { $_.name -in $Name }) }
    elseif (-not $IncludeDisabled) { $mods = @($mods | Where-Object { [bool](Get-TbProp $_ 'enabled' $true) }) }
    foreach ($h in @('powershell', 'pwsh')) {
        $items = @($mods | Where-Object { (Get-TbModuleHosts $_) -contains $h } | ForEach-Object { [pscustomobject]@{ name = $_.name; type = 'Module' } })
        if (-not $items) { continue }
        Write-TbLog "Modules for $(Get-TbHostLabel $h)" 'step'
        [void](Install-TbPackages -HostName $h -Items $items -Force:$Force)
    }
}

function Set-TbModuleEnabled([string]$Name, [bool]$Enabled) {
    $mods = @(Get-TbModules)
    foreach ($m in $mods) { if ($m.name -eq $Name) { $m | Add-Member -NotePropertyName enabled -NotePropertyValue $Enabled -Force } }
    Save-TbModules $mods
}

#endregion

#region Setup: PowerShell 7, shortcuts, app updates ----------------------------------

function Install-TbPwsh {
    if (Get-TbHostPath 'pwsh') { Write-TbLog 'PowerShell 7 is installed' 'ok'; return }
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) { Write-TbLog 'winget not found - install PowerShell 7 manually: https://aka.ms/powershell' 'warn'; return }
    Write-TbLog 'Installing PowerShell 7 via winget...' 'step'
    Write-TbProgress 0 0 'Setup' 'Installing PowerShell 7...'
    & $winget.Path install --id Microsoft.PowerShell --exact --source winget --accept-package-agreements --accept-source-agreements --silent |
        ForEach-Object { if ("$_".Trim() -match '\w{3,}') { Write-TbLog "  $_" 'info' } }
}

function New-TbShortcut {
    param([switch]$Desktop, [switch]$StartMenu)
    $p = Get-TbPaths
    $gui = Join-Path $p.App 'M365Toolbelt.ps1'
    $ws = New-Object -ComObject WScript.Shell
    $targets = @()
    if ($Desktop)   { $targets += Join-Path ([Environment]::GetFolderPath('Desktop')) 'M365 Toolbelt.lnk' }
    if ($StartMenu) { $targets += Join-Path ([Environment]::GetFolderPath('Programs')) 'M365 Toolbelt.lnk' }
    foreach ($lnkPath in $targets) {
        $lnk = $ws.CreateShortcut($lnkPath)
        $lnk.TargetPath = Get-TbHostPath 'powershell'
        $lnk.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$gui`""
        $lnk.WorkingDirectory = $p.App
        $lnk.WindowStyle = 7
        $ico = Join-Path $p.Assets 'M365Toolbelt.ico'
        if (Test-Path $ico) { $lnk.IconLocation = "$ico,0" }
        $lnk.Description = 'M365 Toolbelt - your M365 and Intune admin tools, one click away'
        $lnk.Save()
        Write-TbLog "Shortcut created: $lnkPath" 'ok'
    }
}

function Get-TbAppUpdate {
    # Returns the latest M365 Toolbelt release if it is newer than the running version.
    $app = Get-TbAppInfo
    if (-not $app.Repo) { return $null }
    try { $rel = Invoke-TbGitHubApi "repos/$($app.Repo)/releases/latest" } catch { return $null }
    $tag = [string]$rel.tag_name
    if (Compare-TbVersion $app.Version $tag) { return $null }
    [pscustomobject]@{ Version = $tag; Url = [string]$rel.html_url; Notes = [string]$rel.body }
}

function Update-TbApp {
    # Downloads an M365 Toolbelt release from GitHub and replaces the app files. Your data (user\, tools\) is kept.
    param([string]$Ref)
    $app = Get-TbAppInfo
    if (-not $app.Repo) { throw 'Set the M365 Toolbelt GitHub repository in Settings first.' }
    if (-not $Ref) {
        $u = Get-TbAppUpdate
        if (-not $u) { Write-TbLog "M365 Toolbelt $($app.Version) is up to date" 'ok'; return }
        $Ref = $u.Version
    }
    Write-TbProgress 1 3 'Updating M365 Toolbelt' "Downloading $Ref"
    Initialize-TbNetwork
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('tb_app_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory $tmp | Out-Null
    try {
        $zip = Join-Path $tmp 'app.zip'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest "https://github.com/$($app.Repo)/archive/refs/tags/$Ref.zip" -OutFile $zip -UseBasicParsing -Headers @{ 'User-Agent' = $script:UA } -ErrorAction Stop
        Write-TbProgress 2 3 'Updating M365 Toolbelt' 'Extracting'
        Expand-Archive $zip (Join-Path $tmp 'x') -Force
        $src = (Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1).FullName
        Write-TbProgress 3 3 'Updating M365 Toolbelt' 'Copying files'
        $skip = 'user', 'tools', '.git', '.github'
        foreach ($item in Get-ChildItem $src -Force | Where-Object { $_.Name -notin $skip }) {
            Copy-Item $item.FullName -Destination $script:AppRoot -Recurse -Force
        }
        Get-ChildItem $script:AppRoot -Recurse -File -Include *.ps1, *.psm1, *.cmd | Unblock-File
        Write-TbLog "M365 Toolbelt updated to $Ref - restart it to use the new version" 'ok'
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

#endregion

Export-ModuleMember -Function *-Tb*
