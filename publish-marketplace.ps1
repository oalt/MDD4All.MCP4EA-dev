<#
.SYNOPSIS
    Fills the marketplace submodule with the result of a GitHub build.

.DESCRIPTION
    Downloads the marketplace ZIP of a "Plugin Build" run which stored its results (input upload_artifacts),
    checks that the MCP server package it needs is available on nuget.org, and replaces the content of the
    submodule mcp4ea-marketplace with it. Nothing is committed or pushed: check the changes and publish them
    with the commands which are shown at the end.

    Requires the GitHub CLI (gh), logged in.

.PARAMETER RunId
    ID of the build run. Without it the newest successful run with stored results is used.

.EXAMPLE
    .\publish-marketplace.ps1
#>
[CmdletBinding()]
param(
    [long]$RunId
)

$ErrorActionPreference = 'Stop'

$repository = 'oalt/MDD4All.MCP4EA-dev'
$marketplace = Join-Path $PSScriptRoot 'mcp4ea-marketplace'

$gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
if (-not $gh) { $gh = Join-Path $env:ProgramFiles 'GitHub CLI\gh.exe' }
if (-not (Test-Path $gh)) { throw 'The GitHub CLI (gh) is not installed.' }

function Invoke-Checked([string]$program) {
    $output = & $program @args
    if ($LASTEXITCODE -ne 0) { throw "Failed: $program $args" }
    $output
}

# The submodule must be a clean, current checkout of main, otherwise changes would get lost.
if (-not (Test-Path (Join-Path $marketplace '.git'))) {
    throw "Submodule not found. Run: git submodule update --init mcp4ea-marketplace"
}
if (Invoke-Checked git -C $marketplace status --porcelain) {
    throw "The submodule mcp4ea-marketplace has uncommitted changes."
}
Invoke-Checked git -C $marketplace switch --quiet main
Invoke-Checked git -C $marketplace pull --quiet --ff-only

if (-not $RunId) {
    $runs = Invoke-Checked $gh run list --repo $repository --workflow build.yml --event workflow_dispatch `
        --status success --limit 20 --json databaseId | ConvertFrom-Json
    foreach ($run in $runs) {
        $count = Invoke-Checked $gh api "repos/$repository/actions/runs/$($run.databaseId)/artifacts" --jq '.total_count'
        if ([int]$count -gt 0) { $RunId = $run.databaseId; break }
    }
    if (-not $RunId) { throw "No build with stored results found. Start the workflow with 'upload_artifacts'." }
}

$commit = (Invoke-Checked $gh run view $RunId --repo $repository --json headSha | ConvertFrom-Json).headSha
Write-Host "Build run $RunId of commit $($commit.Substring(0, 7))"

$download = Join-Path $PSScriptRoot "artifacts\publish-$RunId"
if (Test-Path $download) { Remove-Item $download -Recurse -Force }
Invoke-Checked $gh run download $RunId --repo $repository --dir $download

$zip = @(Get-ChildItem $download -Recurse -Filter 'mcp4ea-marketplace-*.zip')
if ($zip.Count -ne 1) { throw "Marketplace ZIP not found in '$download'." }

$content = Join-Path $download 'content'
Expand-Archive $zip[0].FullName $content

function Get-PluginVersion($root) {
    $manifest = Join-Path $root 'plugins\ea-modeling\.claude-plugin\plugin.json'
    if (Test-Path $manifest) { [version](Get-Content $manifest -Raw -Encoding UTF8 | ConvertFrom-Json).version }
}

$newVersion = Get-PluginVersion $content
$oldVersion = Get-PluginVersion $marketplace
if ($oldVersion -and $newVersion -lt $oldVersion) {
    throw "The build contains plugin $newVersion, but $oldVersion is already published."
}

# A published plugin must not require a server package which does not exist.
$configuration = Get-Content (Join-Path $content 'plugins\ea-modeling\.mcp.json') -Raw -Encoding UTF8
if ($configuration -notmatch 'MDD4All\.MCP4EA\.Server@([0-9A-Za-z.-]+)') { throw 'No server version found in .mcp.json.' }
$serverVersion = $Matches[1]
$published = (Invoke-RestMethod 'https://api.nuget.org/v3-flatcontainer/mdd4all.mcp4ea.server/index.json').versions
if ($published -notcontains $serverVersion) {
    $package = Get-ChildItem $download -Recurse -Filter '*.nupkg' | Select-Object -First 1
    throw "MDD4All.MCP4EA.Server $serverVersion is not on nuget.org. Upload it first: $($package.FullName)"
}

# Replace everything, so that removed files do not stay behind.
Get-ChildItem $marketplace -Force | Where-Object Name -ne '.git' | Remove-Item -Recurse -Force
Get-ChildItem $content -Force | Copy-Item -Destination $marketplace -Recurse -Force

$changes = Invoke-Checked git -C $marketplace status --porcelain --untracked-files=all
if (-not $changes) {
    Write-Host "The marketplace already contains plugin $newVersion, nothing to publish."
    return
}

Write-Host "`nPlugin $oldVersion -> $newVersion, server $serverVersion. Changed files:"
$changes | ForEach-Object { Write-Host "  $_" }
Write-Host "`nCheck the changes, for example with: git -C mcp4ea-marketplace diff"
Write-Host "Then publish them:"
Write-Host "  git -C mcp4ea-marketplace add -A"
Write-Host "  git -C mcp4ea-marketplace commit -m `"Release ea-modeling $newVersion`""
Write-Host "  git -C mcp4ea-marketplace push"
Write-Host "  git add mcp4ea-marketplace"
Write-Host "  git commit -m `"Publish ea-modeling $newVersion`""
Write-Host "  git push"
