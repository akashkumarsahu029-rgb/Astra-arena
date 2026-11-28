@echo off
title Astra Arena - build the Windows game
cd /d "%~dp0"
set GODOT=%~dp0Godot_v4.7.2-stable_win64_console.exe
set VER=4.7.2.stable
set TPL=%APPDATA%\Godot\export_templates\%VER%

echo.
echo === Astra Arena: making AstraArena.exe ===
echo.
if exist "%TPL%\windows_release_x86_64.exe" goto build

echo Step 1 of 2: downloading Godot's export templates (about 1 GB, one time only)...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ProgressPreference='SilentlyContinue';" ^
  "$u='https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz';" ^
  "$z=Join-Path $env:TEMP 'godot_templates_4.7.2.zip';" ^
  "Invoke-WebRequest -Uri $u -OutFile $z;" ^
  "$x=Join-Path $env:TEMP 'godot_templates_4.7.2';" ^
  "if (Test-Path $x) { Remove-Item $x -Recurse -Force };" ^
  "Expand-Archive -Path $z -DestinationPath $x -Force;" ^
  "New-Item -ItemType Directory -Force -Path ($env:APPDATA+'\Godot\export_templates\4.7.2.stable') | Out-Null;" ^
  "Copy-Item (Join-Path $x 'templates\*') ($env:APPDATA+'\Godot\export_templates\4.7.2.stable') -Recurse -Force;" ^
  "Remove-Item $z -Force; Remove-Item $x -Recurse -Force"
if not exist "%TPL%\windows_release_x86_64.exe" (
  echo.
  echo Could not download the templates. In Godot use Editor - Manage Export Templates - Download and Install,
  echo then run this file again.
  pause
  exit /b 1
)

:build
echo Step 2 of 2: exporting the game...
"%GODOT%" --headless --path "%~dp0AstraArena" --export-release "Windows Desktop" "%~dp0AstraArena.exe"
echo.
if exist "%~dp0AstraArena.exe" (
  echo DONE: %~dp0AstraArena.exe
) else (
  echo The export did not produce AstraArena.exe - scroll up for the error.
)
echo.
pause
