@echo off
title Block in Firewall - CSI SAP2000 Ultimate 27
cd /d "%~dp0"
setlocal EnableDelayedExpansion

:: Auto-elevate to admin
net.exe session 1>NUL 2>NUL || (
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cls
echo ===============================================================================
echo                        Absolute Computer
echo                     www.absolutecomputer.com
echo ===============================================================================
echo.
echo                  Block in Firewall - CSI SAP2000 Ultimate 27
echo ===============================================================================
echo.

:: Backup hosts file
set "hosts=%windir%\system32\drivers\etc\hosts"
set "hosts_bak=%windir%\system32\drivers\etc\hosts.backup"

if not exist "%hosts_bak%" (
    copy "%hosts%" "%hosts_bak%" /y >nul
    echo [INFO] Backup hosts file created.
) else (
    echo [INFO] Backup already exists.
)
echo.

:: Block domains
echo [*] Blocking license domains...
for %%d in (license.csiamerica.com licensing.computersandstructures.com activation.csiamerica.com) do (
    findstr /i /c:"%%d" "%hosts%" >nul
    if !errorlevel! equ 0 (
        echo     [SKIP] %%d - Already blocked.
    ) else (
        echo 127.0.0.1 %%d>> "%hosts%"
        echo     [OK] %%d - Blocked.
    )
)
echo.

:: Block via Windows Firewall
set "appFolder=C:\Program Files\Computers and Structures\SAP2000 27"
if exist "!appFolder!" (
    echo [*] Blocking SAP2000 executables in Windows Firewall...
    for /r "!appFolder!" %%F in (*.exe) do (
        netsh advfirewall firewall add rule name="Block SAP2000 - %%~nxF" dir=out program="%%F" action=block >nul 2>&1
        if !errorlevel! equ 0 (
            echo     [OK] Blocked: %%~nxF
        ) else (
            echo     [SKIP] Already blocked: %%~nxF
        )
    )
) else (
    echo [*] Install folder not found.
    echo     Install SAP2000 dulu, lalu jalankan script ini lagi.
)

echo.
echo ===============================================================================
echo.
echo Done!
pause
