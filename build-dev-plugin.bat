@echo off
rem Creates a local development copy of the ea-modeling plugin (batch version of
rem build-dev-plugin.ps1, keep both in sync).
rem
rem The checked-in plugin always references the released NuGet package in its .mcp.json.
rem This script builds artifacts\dev-plugin\ea-modeling (ignored by Git), publishes the
rem MCP server into it and writes a .mcp.json that starts this local build.
rem The skills folder is a junction, so edits take effect directly in the sources.
rem
rem Close Claude Code sessions using the dev plugin before running the script again,
rem because a running server locks its DLLs.
rem
rem Usage: build-dev-plugin.bat [Debug^|Release] [EaServerUrl] [EaServerTaskName]

setlocal EnableExtensions DisableDelayedExpansion

set "CONFIGURATION=%~1"
if not defined CONFIGURATION set "CONFIGURATION=Debug"
set "EA_SERVER_URL=%~2"
if not defined EA_SERVER_URL set "EA_SERVER_URL=http://localhost:5295"
rem Scheduled task the MCP server runs if the EaServer is not reachable.
set "EA_SERVER_TASK=%~3"
if not defined EA_SERVER_TASK set "EA_SERVER_TASK=MCP4EA-EaServer"

if /i not "%CONFIGURATION%"=="Debug" if /i not "%CONFIGURATION%"=="Release" (
    echo ERROR: Configuration must be Debug or Release.
    exit /b 1
)

set "ROOT=%~dp0"
set "PLUGIN_SOURCE=%ROOT%ea-modeling-plugin\ea-modeling"
set "PLUGIN_TARGET=%ROOT%artifacts\dev-plugin\ea-modeling"
set "SERVER_PROJECT=%ROOT%src\MDD4All.MCP4EA.Server\src\MDD4All.MCP4EA.Server\MDD4All.MCP4EA.Server-dev.csproj"
set "SKILLS_SOURCE=%PLUGIN_SOURCE%\skills"
set "SKILLS_LINK=%PLUGIN_TARGET%\skills"
set "SERVER_TARGET=%PLUGIN_TARGET%\server"
set "MCP_JSON=%PLUGIN_TARGET%\.mcp.json"

if not exist "%PLUGIN_SOURCE%\.claude-plugin\plugin.json" (
    echo ERROR: Plugin sources not found in "%PLUGIN_SOURCE%".
    echo Run: git submodule update --init --recursive
    exit /b 1
)

rem Remove the junction on its own first, so that the recursive delete below can never
rem reach the real skills folder. rmdir without /s removes a junction but fails on a
rem real folder with content.
if exist "%SKILLS_LINK%" (
    rmdir "%SKILLS_LINK%"
    if errorlevel 1 (
        echo ERROR: "%SKILLS_LINK%" is not a junction. Check its content and remove it manually.
        exit /b 1
    )
)

if exist "%PLUGIN_TARGET%" rmdir /s /q "%PLUGIN_TARGET%"
if exist "%PLUGIN_TARGET%" (
    echo ERROR: "%PLUGIN_TARGET%" could not be deleted. Close all sessions using the dev plugin.
    exit /b 1
)
mkdir "%PLUGIN_TARGET%"
if errorlevel 1 exit /b 1

for /f "delims=" %%N in ('dir /b /a "%PLUGIN_SOURCE%"') do (
    if /i not "%%N"=="skills" if /i not "%%N"=="server" if /i not "%%N"==".mcp.json" (
        if exist "%PLUGIN_SOURCE%\%%N\*" (
            xcopy "%PLUGIN_SOURCE%\%%N" "%PLUGIN_TARGET%\%%N" /e /i /h /y /q >nul || goto :copyfailed
        ) else (
            copy /y "%PLUGIN_SOURCE%\%%N" "%PLUGIN_TARGET%\" >nul || goto :copyfailed
        )
    )
)

dotnet publish "%SERVER_PROJECT%" --configuration %CONFIGURATION% --output "%SERVER_TARGET%"
if errorlevel 1 (
    echo ERROR: dotnet publish failed.
    exit /b 1
)

mklink /J "%SKILLS_LINK%" "%SKILLS_SOURCE%" >nul
if errorlevel 1 (
    echo ERROR: Could not create the skills junction.
    exit /b 1
)

rem The server name must match the one in the checked-in .mcp.json, so that tool names
rem are the same for the development and the released plugin.
> "%MCP_JSON%" echo {
>>"%MCP_JSON%" echo   "mcpServers": {
>>"%MCP_JSON%" echo     "enterprise-architect": {
>>"%MCP_JSON%" echo       "type": "stdio",
>>"%MCP_JSON%" echo       "command": "dotnet",
>>"%MCP_JSON%" echo       "args": [
>>"%MCP_JSON%" echo         "${CLAUDE_PLUGIN_ROOT}/server/MDD4All.MCP4EA.Server.dll",
>>"%MCP_JSON%" echo         "--ea-server-url",
>>"%MCP_JSON%" echo         "%EA_SERVER_URL%",
>>"%MCP_JSON%" echo         "--ea-server-task",
>>"%MCP_JSON%" echo         "%EA_SERVER_TASK%"
>>"%MCP_JSON%" echo       ]
>>"%MCP_JSON%" echo     }
>>"%MCP_JSON%" echo   }
>>"%MCP_JSON%" echo }

echo.
echo Development plugin created in %PLUGIN_TARGET%
echo Register the EaServer task once (register-easerver-task.ps1). Then start a new session in the
echo Claude desktop app (local marketplace .claude-plugin\marketplace.json) or run:
echo   claude --plugin-dir .\artifacts\dev-plugin\ea-modeling
exit /b 0

:copyfailed
echo ERROR: Copying the plugin files failed.
exit /b 1
