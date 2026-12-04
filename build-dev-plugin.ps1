<#
.SYNOPSIS
    Creates a local development copy of the ea-modeling plugin.

.DESCRIPTION
    The checked-in plugin always references the released NuGet package in its .mcp.json.
    This script builds artifacts/dev-plugin/ea-modeling (ignored by Git), publishes the
    MCP server into it and writes a .mcp.json that starts this local build.
    The skills folder is a junction, so edits take effect directly in the sources.

    Close Claude Code sessions using the dev plugin before running the script again,
    because a running server locks its DLLs.

.EXAMPLE
    .\build-dev-plugin.ps1
    claude --plugin-dir .\artifacts\dev-plugin\ea-modeling
#>
[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug',

    [string]$EaServerUrl = 'http://localhost:5295',

    # Scheduled task the MCP server runs if the EaServer is not reachable,
    # see register-easerver-task.ps1.
    [string]$EaServerTaskName = 'MCP4EA-EaServer'
)

$ErrorActionPreference = 'Stop'

$pluginSource = Join-Path $PSScriptRoot 'ea-modeling-plugin\ea-modeling'
$pluginTarget = Join-Path $PSScriptRoot 'artifacts\dev-plugin\ea-modeling'
$serverProject = Join-Path $PSScriptRoot 'src\MDD4All.MCP4EA.Server\src\MDD4All.MCP4EA.Server\MDD4All.MCP4EA.Server-dev.csproj'
$skillsSource = Join-Path $pluginSource 'skills'
$skillsLink = Join-Path $pluginTarget 'skills'
$serverTarget = Join-Path $pluginTarget 'server'

if (-not (Test-Path (Join-Path $pluginSource '.claude-plugin\plugin.json'))) {
    throw "Plugin sources not found in '$pluginSource'. Run: git submodule update --init --recursive"
}

# Remove the junction on its own first. A recursive delete in Windows PowerShell can
# follow a junction and delete the files of the real skills folder.
if (Test-Path $skillsLink) {
    $item = Get-Item $skillsLink -Force
    if (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "'$skillsLink' is not a junction. Check its content and remove it manually."
    }
    [IO.Directory]::Delete($skillsLink)
}

if (Test-Path $pluginTarget) {
    Remove-Item $pluginTarget -Recurse -Force
}
New-Item -ItemType Directory -Force $pluginTarget | Out-Null

Get-ChildItem $pluginSource -Force |
    Where-Object { $_.Name -notin 'skills', 'server', '.mcp.json' } |
    ForEach-Object { Copy-Item $_.FullName -Destination $pluginTarget -Recurse -Force }

dotnet publish $serverProject --configuration $Configuration --output $serverTarget
if ($LASTEXITCODE -ne 0) {
    throw "dotnet publish failed (exit code $LASTEXITCODE)."
}

New-Item -ItemType Junction -Path $skillsLink -Target $skillsSource | Out-Null

# The server name must match the one in the checked-in .mcp.json, so that tool names
# are the same for the development and the released plugin.
$mcpConfiguration = [ordered]@{
    mcpServers = [ordered]@{
        'enterprise-architect' = [ordered]@{
            type    = 'stdio'
            command = 'dotnet'
            args    = @(
                '${CLAUDE_PLUGIN_ROOT}/server/MDD4All.MCP4EA.Server.dll',
                '--ea-server-url',
                $EaServerUrl,
                '--ea-server-task',
                $EaServerTaskName
            )
        }
    }
}
$json = $mcpConfiguration | ConvertTo-Json -Depth 5
# Write UTF-8 without BOM.
[IO.File]::WriteAllText((Join-Path $pluginTarget '.mcp.json'), $json, (New-Object Text.UTF8Encoding($false)))

Write-Host ''
Write-Host "Development plugin created in $pluginTarget"
Write-Host 'Register the EaServer task once (.\register-easerver-task.ps1). Then start a new session in the'
Write-Host 'Claude desktop app (local marketplace .claude-plugin\marketplace.json) or run:'
Write-Host '  claude --plugin-dir .\artifacts\dev-plugin\ea-modeling'
