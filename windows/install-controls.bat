@echo off
chcp 65001 >nul
echo ============================================
echo  Stick it to the Man - DualShock 4 controls
echo ============================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-controls.ps1" %*
echo.
pause
