@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\corel.ps1" %*
echo.
pause
