<#
.SYNOPSIS
    Registers the Windows scheduled task that starts the EaServer on demand.

.DESCRIPTION
    The MCP server does not start the EaServer itself, it runs this task instead. The task has
    no time trigger and runs in the session of the current user. An existing task with the same
    name is replaced.

    Stop the task before rebuilding the EaServer, because the running process locks its files:
    Stop-ScheduledTask -TaskName MCP4EA-EaServer

    Remove it with:
    Unregister-ScheduledTask -TaskName MCP4EA-EaServer -Confirm:$false

.EXAMPLE
    .\register-easerver-task.ps1 -ProjectDirectory C:\Models
#>
[CmdletBinding()]
param(
    [string]$ProjectDirectory,

    [string]$EaServerUrl = 'http://localhost:5295',

    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug',

    [string]$TaskName = 'MCP4EA-EaServer'
)

$ErrorActionPreference = 'Stop'

if (-not $ProjectDirectory) {
    $ProjectDirectory = Join-Path $PSScriptRoot 'EA'
}
# A trailing backslash would escape the closing quote of the argument.
$ProjectDirectory = (Resolve-Path $ProjectDirectory).ProviderPath.TrimEnd('\')

$executable = Join-Path $PSScriptRoot "src\MDD4All.MCP4EA.EaServer\src\MDD4All.MCP4EA.EaServer\bin\$Configuration\net8.0\MDD4All.MCP4EA.EaServer.exe"
if (-not (Test-Path $executable)) {
    throw "EaServer not found: '$executable'. Build the EaServer project first."
}

$action = New-ScheduledTaskAction -Execute $executable `
    -Argument "--project-directory `"$ProjectDirectory`" --urls $EaServerUrl" `
    -WorkingDirectory (Split-Path $executable)
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Seconds 0)

Register-ScheduledTask -TaskName $TaskName -Action $action -Settings $settings -Force `
    -Description 'MCP4EA: starts the EaServer on demand' | Out-Null

Write-Host "Scheduled task '$TaskName' registered."
Write-Host "  EaServer:          $executable"
Write-Host "  Project directory: $ProjectDirectory"
Write-Host "  URL:               $EaServerUrl"
