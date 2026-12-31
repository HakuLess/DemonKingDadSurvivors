@echo off
set "GODOT_EXE=E:\DevTools\Godot\4.7.2\godot.exe"
if not exist "%GODOT_EXE%" (
  echo Godot was not found at "%GODOT_EXE%".
  exit /b 1
)
"%GODOT_EXE%" --editor --path "%~dp0"
