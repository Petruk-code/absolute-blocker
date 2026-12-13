@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\unblock.ps1" %*
echo.
pause
