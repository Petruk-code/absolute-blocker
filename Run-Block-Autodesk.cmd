@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0dist\autodesk.ps1" %*
echo.
pause
