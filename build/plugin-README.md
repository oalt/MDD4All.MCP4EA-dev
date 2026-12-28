# ea-modeling {VERSION}

Claude Code plugin which connects Sparx Systems Enterprise Architect (EA) through the MCP4EA MCP server.

## Requirements

- Windows with Enterprise Architect. Tested with EA 14.1 and 17.1 (32-bit), other versions are not tested.
- EA model files in `.eap` or `.eapx` format. `.qea` files are not listed by the plugin.
- .NET 10 SDK (for `dnx`, which starts the MCP server from the NuGet package `MDD4All.MCP4EA.Server`)

## Installation

```powershell
claude plugin marketplace add specificator/mcp4ea-marketplace
```

```powershell
claude plugin install ea-modeling@specificator
```

Nothing has to be set up. Your EA models can be in any folder: tell Claude in the chat where a model is, or where
a new one shall be created and what its name is. Without such a statement Claude chooses or asks. Use
`/mcp` to check whether the MCP server is connected. The first start takes longer, because the package is
downloaded.

## What happens on your computer

At the first access to EA the MCP server

- copies the EaServer, the process which talks to EA, to `%LOCALAPPDATA%\MCP4EA`,
- registers the Windows scheduled task `MCP4EA-EaServer-Plugin` for your user and starts it.
  The EaServer listens on `http://localhost:5297` and keeps running after the session has ended. It only
  accepts requests with the access token stored in `%LOCALAPPDATA%\MCP4EA\easerver.token`.

A new version of the plugin updates the EaServer automatically.

## Your model data

Model content which Claude reads through this plugin (names, notes, tagged values, diagrams and so on) is sent
to Anthropic as part of the conversation. Check that you are allowed to share the content of your models.

## Trademarks

This is an independent project. It is not affiliated with or endorsed by Sparx Systems. Enterprise Architect
is a product of Sparx Systems Pty Ltd.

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
