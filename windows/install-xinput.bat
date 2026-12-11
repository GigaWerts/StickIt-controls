@echo off
rem XInput layout (DS4Windows or Steam Input enabled)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-controls.ps1" -Layout xinput
pause
