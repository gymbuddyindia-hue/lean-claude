@echo off
rem Lean Claude. Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
rem Installs the "lean" plugin for Claude Code on this computer.
setlocal
set "SRC=%~dp0"
set "CFG=%USERPROFILE%\.claude"
if defined CLAUDE_CONFIG_DIR set "CFG=%CLAUDE_CONFIG_DIR%"
set "DEST=%CFG%\lean-claude"
set "CLAUDE=claude"
where claude >nul 2>&1
if not errorlevel 1 goto found
if not defined CLAUDE_CODE_EXECPATH goto noclaude
set "CLAUDE=%CLAUDE_CODE_EXECPATH%"
:found
xcopy "%SRC%.claude-plugin" "%DEST%\.claude-plugin\" /E /I /Y /Q >nul || goto failed
xcopy "%SRC%plugins" "%DEST%\plugins\" /E /I /Y /Q >nul || goto failed
rem The guard version that needs no Node.js.
copy /Y "%DEST%\plugins\lean\hooks\no-node\windows.json" "%DEST%\plugins\lean\hooks\hooks.json" >nul || goto failed
call "%CLAUDE%" plugin marketplace add "%DEST%" || goto failed
call "%CLAUDE%" plugin install lean@lean-claude || goto failed
call "%CLAUDE%" plugin update lean@lean-claude || goto failed
echo.
echo Installed. Open a NEW Claude Code session and type:  /lean:setup
if not defined LEAN_NO_PAUSE pause
exit /b 0
:noclaude
echo Claude Code was not found. Install it first, or see part 2 of START-HERE.html.
:failed
echo Not installed. See the message above.
if not defined LEAN_NO_PAUSE pause
exit /b 1
