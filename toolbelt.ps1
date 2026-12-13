<#
.SYNOPSIS
    M365 Toolbelt command line - everything the GUI does, without the GUI.

.EXAMPLE
    .\toolbelt.ps1                                   # status of tools and modules
    .\toolbelt.ps1 update                            # update modules and tools
    .\toolbelt.ps1 tools -Id intune-management       # install/update one tool
    .\toolbelt.ps1 modules -Id Microsoft.Graph       # install/update one module
    .\toolbelt.ps1 launch -Id device-offboarding-manager
    .\toolbelt.ps1 add https://github.com/owner/repo # add a tool from GitHub or the PowerShell Gallery
#>
param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'setup', 'setup-pwsh', 'update', 'tools', 'modules', 'launch', 'add', 'shortcut', 'selfupdate')]
    [string]$Action = 'status',
    [Parameter(Position = 1)][string]$Source,
    [string[]]$Id,
    [switch]$Force,
    [switch]$Pause
)

Import-Module (Join-Path $PSScriptRoot 'lib\M365Toolbelt.psm1') -Force
# When started with -File a list arrives as "a,b"
if ($Id) { $Id = @($Id -split ',' | ForEach-Object { $_.Trim(" '`"") } | Where-Object { $_ }) }

$exit = 0
try {
    switch ($Action) {
        'status' {
            Write-Host "`nTools" -ForegroundColor Cyan
            Get-TbToolStatus | Format-Table Name, Category, Host, Installed, Latest, Status -AutoSize | Out-Host
            Write-Host 'Modules' -ForegroundColor Cyan
            Get-TbModuleStatus | Format-Table Name, Host, Installed, Latest, Status -AutoSize | Out-Host
        }
        'setup' {
            Install-TbPwsh
            Install-TbModules
            $exit = Update-TbTools
            New-TbShortcut -Desktop -StartMenu
        }
        'update' {
            Install-TbModules -Force:$Force
            $exit = Update-TbTools -Force:$Force
        }
        'tools'   { $exit = Update-TbTools -Id $Id -Force:$Force }
        'modules' { if ($Id) { Install-TbModules -Name $Id -Force:$Force } else { Install-TbModules -Force:$Force } }
        'launch'  { foreach ($t in (Get-TbTools | Where-Object { $_.id -in $Id })) { Start-TbTool $t } }
        'add' {
            if (-not $Source) { throw 'Usage: .\toolbelt.ps1 add <GitHub URL | PowerShell Gallery URL | package name>' }
            $tool = Resolve-TbToolSource $Source
            $tool.PSObject.Properties.Remove('candidates')
            $tool = Add-TbTool $tool
            Write-TbLog "Added '$($tool.name)' (id: $($tool.id)). Edit details in tools.json if needed." 'ok'
            $exit = Update-TbTools -Id $tool.id
        }
        'shortcut'   { New-TbShortcut -Desktop -StartMenu }
        'setup-pwsh' { Install-TbPwsh }
        'selfupdate' { Update-TbApp -Ref $Source }
    }
} catch {
    Write-TbLog $_.Exception.Message 'error'
    $exit = 1
} finally {
    Write-TbLog 'Done.' 'ok'
    if ($Pause) { Read-Host 'Press Enter to close' | Out-Null }
}
exit ([int]($exit -as [int]))
