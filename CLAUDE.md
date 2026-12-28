# MCP4EA development repository

Development repository of the Claude Code plugin `ea-modeling`, which connects Sparx Systems Enterprise
Architect (EA) through an own MCP server. Windows only, needs EA. Code, skills and repository documentation are
written in English, the project owner communicates in German.

## Architecture

```
Claude Code ── skills (domain knowledge)
     │
     │ stdio (MCP)
     ▼
MCP4EA.Server ── HTTP on localhost + access token ──> MCP4EA.EaServer ── COM ──> Enterprise Architect
```

- **Skills** say *what* to model. Tool parameters are described by the tools, EA/COM quirks by
  `src/MDD4All.MCP4EA.Server/src/MDD4All.MCP4EA.Server/Instructions/ServerInstructions.md`.
- **MCP server** is only an HTTP client without COM. Its tools are in `Tools/`, its resources (`ea://...`) in
  `Resources/`.
- **EaServer** is a self-contained x86 ASP.NET process which does all EA access
  (`Repository/EaComRepository.cs`). It is started through a Windows scheduled task, never as a child of the MCP
  server, because EA's COM interface is not reliable there.
- **DataModels.Contracts** holds the classes shared by both processes, including the access token.
- Protection of the EaServer: token in `%LOCALAPPDATA%\MCP4EA\easerver.token`, host filtering for localhost,
  Swagger only in the Development environment. Only `/api/health` needs no token.

## Submodules

Almost all content is in submodules (nested ones below the plugin):

| Path | Content | Branch |
|---|---|---|
| `ea-modeling-plugin` | plugin (`ea-modeling/`: manifest, `.mcp.json`, `templates/`, README) | `main` |
| `ea-modeling-plugin/ea-modeling/skills/*` | one repository per skill, each with a `SKILL.md` | `main` |
| `src/MDD4All.MCP4EA.Server` | MCP server and its tests | `dev` |
| `src/MDD4All.MCP4EA.EaServer` | EaServer | `dev` |
| `src/MDD4All.MCP4EA.DataModels.Contracts` | shared classes | `dev` |
| `src/MDD4All.EAFacade.*`, `src/MDD4All.EnterpriseArchitect.Manipulations` | EA libraries | `dev` |

- Commit and push from the inside out: skill, then plugin, then main repository. Otherwise the GitHub build
  cannot find the referenced commits.
- `git submodule update` leaves submodules with a detached HEAD. Switch to the branch above before committing.
- The projects to build are the `*-dev.csproj` files (solution `src/MDD4All.MCP4EA-dev.sln`), which use project
  references. The files without `-dev` are not used by the build here.
- New skill: create its repository, then in `ea-modeling-plugin` run
  `git submodule add -b main <url> ea-modeling/skills/<name>`. The build copies all skills and templates.
- All repositories are public. The GitHub build would use the secret `SUBMODULES_TOKEN` for private ones.

## Development and release configuration

| | Development | Release (installed plugin) |
|---|---|---|
| MCP server | `dotnet run` from the sources | `dnx MDD4All.MCP4EA.Server@<server version>` |
| EaServer port | 5295 | 5297 |
| Scheduled task | `MCP4EA-EaServer`, registered by `register-easerver-task.ps1` | `MCP4EA-EaServer-Plugin`, installed by the MCP server |

- Skills are used in both setups and describe the **release** values.
- Release templates of `.mcp.json` and the READMEs are in `build/`, not in the plugin folder.
- The dev `.mcp.json` path only works while the plugin is a submodule here. The local marketplace is
  `.claude-plugin/marketplace.json`. Details: `ea-modeling-plugin/ea-modeling/README.md`.
- A running EaServer locks its files. Stop the task before rebuilding it, and rebuild it after changes,
  otherwise the old one keeps running.

## Versions and release

- **Plugin version**: `Version.txt` + build number, new with every build.
- **Server version**: `ServerVersion.txt`, raised by hand when server, EaServer or one of their libraries
  changes. A change of only skills or templates needs no new NuGet package. The build warns if `src/` changed
  since the server version was raised.
- `.github/workflows/build.yml` builds package and marketplace content but publishes nothing. With the input
  `upload_artifacts` a manual run stores both for download.
- Release order: NuGet package to nuget.org (only if the server version is new, a published version cannot be
  replaced), then the marketplace content. The marketplace repository `specificator/mcp4ea-marketplace` is the
  submodule `mcp4ea-marketplace/` (branch `main`). Its content is generated, never edit it by hand: replace all
  of it with the content of the build's ZIP, commit, push, then commit the submodule reference here.
  `.\publish-marketplace.ps1` does the download and replacement from the newest build with stored results,
  checks the server package on nuget.org and prints the commands for commit and push.
- Publishing is done or explicitly approved by the project owner.
- The repositories are public: never commit secrets, customer models or personal data.

## Tests

The tests start EA, so the GitHub build does not run them. Run them locally with no unsaved work open in EA:

```powershell
dotnet test src\MDD4All.MCP4EA.Server\src\MDD4All.MCP4EA.Server.Tests\MDD4All.MCP4EA.Server.Tests-dev.csproj
```

```powershell
dotnet test src\MDD4All.EAFacade.DataAccess.Cached\src\MDD4All.EAFacade.DataAccess.Cached.Tests\MDD4All.EAFacade.DataAccess.Cached.Tests.csproj
```

They test the EaServer's repository class directly, not the way over MCP, HTTP and token. To test that, install
a downloaded release locally: add the folder with the `.nupkg` as NuGet source, add the extracted ZIP as
marketplace and install `ea-modeling@specificator`. In Git Bash call `dnx.cmd` instead of `dnx`.

## Modeling and EA notes

- EA write calls must be sequential, never in parallel.
- `ea-modeling/templates/` holds the empty models (`Empty.eapx`, `EmptyFMC4SE.eapx`) which are copied to start a
  new model. `EA/` holds test models for development. Models can be in any folder, `open_project` takes their full path.
- Tested EA versions: 14.1 and 17.1 (32-bit). The server lists `.eap`/`.eapx` files, not `.qea`.
