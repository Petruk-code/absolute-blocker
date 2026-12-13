@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\etabs.ps1" %*
echo.
pause
