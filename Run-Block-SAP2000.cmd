@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\sap2000.ps1" %*
echo.
pause
