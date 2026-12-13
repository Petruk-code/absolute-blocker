@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\adobe.ps1" %*
echo.
pause
