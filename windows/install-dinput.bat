@echo off
rem DirectInput layout (DS4 plugged directly, no DS4Windows/Steam Input)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-controls.ps1" -Layout dinput
pause
