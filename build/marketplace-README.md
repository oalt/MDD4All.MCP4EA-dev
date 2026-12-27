# MCP4EA marketplace

Claude Code plugin marketplace with the `ea-modeling` plugin ({VERSION}) for Sparx Systems Enterprise Architect.

## Requirements

- Windows with Enterprise Architect (tested with EA 14.1 and 17.1, 32-bit)
- .NET 10 SDK

Model content which Claude reads through the plugin is sent to Anthropic. This is an independent project, not
affiliated with or endorsed by Sparx Systems.

## Installation

```powershell
claude plugin marketplace add specificator/mcp4ea-marketplace
```

```powershell
claude plugin install ea-modeling@specificator
```

When the plugin is enabled, it asks for the folder with your EA models. See the
[plugin README](plugins/ea-modeling/README.md) for details.

The content of this repository is generated, do not edit it by hand.
