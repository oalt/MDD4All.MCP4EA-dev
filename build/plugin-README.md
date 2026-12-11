# ea-modeling {VERSION}

Claude Code plugin which connects Sparx Systems Enterprise Architect (EA) through the MCP4EA MCP server.

## Requirements

- Windows with Enterprise Architect
- .NET 10 SDK (for `dnx`, which starts the MCP server from the NuGet package `MDD4All.MCP4EA.Server`)

## Installation

```powershell
claude plugin marketplace add specificator/mcp4ea-marketplace
```

```powershell
claude plugin install ea-modeling@specificator
```

When the plugin is enabled, it asks for the folder with your EA models. Nothing else has to be set up. Use
`/mcp` to check whether the MCP server is connected. The first start takes longer, because the package is
downloaded.

## What happens on your computer

At the first access to EA the MCP server

- copies the EaServer, the process which talks to EA, to `%LOCALAPPDATA%\MCP4EA`,
- registers the Windows scheduled task `MCP4EA-EaServer-Plugin` for your user and starts it.
  The EaServer listens on `http://localhost:5297` and keeps running after the session has ended.

A new version of the plugin updates the EaServer automatically.

## Uninstall

Uninstalling the plugin keeps the task and the folder. Remove them with:

```powershell
Stop-ScheduledTask -TaskName MCP4EA-EaServer-Plugin
```

```powershell
Unregister-ScheduledTask -TaskName MCP4EA-EaServer-Plugin -Confirm:$false
```

```powershell
Remove-Item "$env:LOCALAPPDATA\MCP4EA" -Recurse
```
