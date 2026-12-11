@echo off
chcp 65001 >nul
echo ============================================
echo  Stick it to the Man - clean overrides
echo ============================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0clean-registry.ps1" %*
echo.
pause
