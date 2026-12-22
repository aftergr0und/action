@echo off
set "GODOT=%USERPROFILE%\Godot\4.8-stable\Godot_v4.8-stable_win64.exe"
set "GAME=%~dp0game"
if not exist "%GODOT%" (
  echo Godot was not found: "%GODOT%"
  pause
  exit /b 1
)
if not exist "%GAME%\.godot\imported" "%GODOT%" --headless --path "%GAME%" --import
start "" "%GODOT%" --path "%GAME%"
