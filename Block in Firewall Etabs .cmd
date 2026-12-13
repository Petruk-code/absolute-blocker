@echo off
chcp 65001 >nul
title Block in Firewall _ Absolute Computer
setlocal EnableDelayedExpansion
set ver=v3
set brandecho=~~~~~~~~~~~~~~~~~~~ Absolute Computer ~~~~~~~~~~~~~~~~~~~
net session >nul 2>&1||(
powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b
)
color 0B & mode con:cols=90 lines=24
echo.
@echo     ¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦+     ¦¦+   ¦¦+¦¦¦¦¦¦¦¦+¦¦¦¦¦¦¦+
@echo    ¦¦+--¦¦+¦¦+--¦¦+¦¦+----+¦¦+---¦¦+¦¦¦     ¦¦¦   ¦¦¦+--¦¦+--+¦¦+----+
@echo    ¦¦¦¦¦¦¦¦¦¦¦¦¦¦++¦¦¦¦¦¦¦+¦¦¦   ¦¦¦¦¦¦     ¦¦¦   ¦¦¦   ¦¦¦   ¦¦¦¦¦+  
@echo    ¦¦+--¦¦¦¦¦+--¦¦++----¦¦¦¦¦¦   ¦¦¦¦¦¦     ¦¦¦   ¦¦¦   ¦¦¦   ¦¦+--+  
@echo    ¦¦¦  ¦¦¦¦¦¦¦¦¦++¦¦¦¦¦¦¦¦+¦¦¦¦¦¦++¦¦¦¦¦¦¦++¦¦¦¦¦¦++   ¦¦¦   ¦¦¦¦¦¦¦+
@echo    +-+  +-++-----+ +------+ +-----+ +------+ +-----+    +-+   +------+
@echo      ¦¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦¦+   ¦¦¦+¦¦¦¦¦¦+ ¦¦+   ¦¦+¦¦¦¦¦¦¦¦+¦¦¦¦¦¦¦+¦¦¦¦¦¦+ 
@echo     ¦¦+----+¦¦+---¦¦+¦¦¦¦+ ¦¦¦¦¦¦¦+--¦¦+¦¦¦   ¦¦¦+--¦¦+--+¦¦+----+¦¦+--¦¦+
@echo     ¦¦¦     ¦¦¦   ¦¦¦¦¦+¦¦¦¦+¦¦¦¦¦¦¦¦¦++¦¦¦   ¦¦¦   ¦¦¦   ¦¦¦¦¦+  ¦¦¦¦¦¦++
@echo     ¦¦¦     ¦¦¦   ¦¦¦¦¦¦+¦¦++¦¦¦¦¦+---+ ¦¦¦   ¦¦¦   ¦¦¦   ¦¦+--+  ¦¦+--¦¦+
@echo     +¦¦¦¦¦¦++¦¦¦¦¦¦++¦¦¦ +-+ ¦¦¦¦¦¦     +¦¦¦¦¦¦++   ¦¦¦   ¦¦¦¦¦¦¦+¦¦¦  ¦¦¦
@echo      +-----+ +-----+ +-+     +-++-+      +-----+    +-+   +------++-+  +-+
echo.
@echo    ========================================================================
echo.
echo %~f0 | find /i "temp" >nul && (
for /f "tokens=4 delims=. " %%v in ('ver') do set vernum=%%v
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   ERROR   ' White Red"
echo - This script cannot be run from WinRAR or temp folders.
echo - First, extract the compressed file, then run.
echo.&echo %brandecho%&echo.&echo Press any key to Exit . . .&pause>nul&exit /b
)
for /f "tokens=4 delims=. " %%a in ('ver') do set version=%%a
for %%p in (private public) do for /f "tokens=2" %%a in ('netsh advfirewall show %%pprofile state ^| findstr "State"') do set %%p_state=%%a
if /i not "!private_state!"=="ON" goto :FirewallDisabled
if /i not "!public_state!"=="ON" goto :FirewallDisabled
set "appFolder=C:\Program Files\Computers and Structures\ETABS 23"
if not exist "%appFolder%" (
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   ERROR   ' White Red"
echo - The specified folder does not exist:
echo   "%appFolder%"
echo - Please check the path and try again.
echo.&echo %brandecho%&echo.&echo Press any key to Exit . . .&pause>nul&exit /b
)
set "blockedList="&set "alreadyBlockedList="&set "dotCount=0"&set "excludeList=uninstall unin VC_redist dotNetFx"
echo.&<nul set /p="Please wait"
for /r "%appFolder%" %%F in (*.exe) do (
set "exeName=%%~nF"&set "skip=0"
for %%E in (%excludeList%) do if /I "!exeName!" neq "!exeName:%%E=!" set "skip=1"
if "!skip!"=="0" call :CheckAndAddToFirewall "%%F" "%%~nF"
<nul set /p="."&set /a dotCount+=1
if !dotCount! geq 50 (
echo.&<nul set /p="Please wait"&set dotCount=0
)
)
cls&color 0B&mode con:cols=90 lines=35
powershell -Command "\$Host.UI.RawUI.BufferSize = New-Object System.Management.Automation.Host.Size(90, 50)"
echo.
@echo     ¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦+     ¦¦+   ¦¦+¦¦¦¦¦¦¦¦+¦¦¦¦¦¦¦+
@echo    ¦¦+--¦¦+¦¦+--¦¦+¦¦+----+¦¦+---¦¦+¦¦¦     ¦¦¦   ¦¦¦+--¦¦+--+¦¦+----+
@echo    ¦¦¦¦¦¦¦¦¦¦¦¦¦¦++¦¦¦¦¦¦¦+¦¦¦   ¦¦¦¦¦¦     ¦¦¦   ¦¦¦   ¦¦¦   ¦¦¦¦¦+  
@echo    ¦¦+--¦¦¦¦¦+--¦¦++----¦¦¦¦¦¦   ¦¦¦¦¦¦     ¦¦¦   ¦¦¦   ¦¦¦   ¦¦+--+  
@echo    ¦¦¦  ¦¦¦¦¦¦¦¦¦++¦¦¦¦¦¦¦¦+¦¦¦¦¦¦++¦¦¦¦¦¦¦++¦¦¦¦¦¦++   ¦¦¦   ¦¦¦¦¦¦¦+
@echo    +-+  +-++-----+ +------+ +-----+ +------+ +-----+    +-+   +------+
@echo      ¦¦¦¦¦¦+ ¦¦¦¦¦¦+ ¦¦¦+   ¦¦¦+¦¦¦¦¦¦+ ¦¦+   ¦¦+¦¦¦¦¦¦¦¦+¦¦¦¦¦¦¦+¦¦¦¦¦¦+ 
@echo     ¦¦+----+¦¦+---¦¦+¦¦¦¦+ ¦¦¦¦¦¦¦+--¦¦+¦¦¦   ¦¦¦+--¦¦+--+¦¦+----+¦¦+--¦¦+
@echo     ¦¦¦     ¦¦¦   ¦¦¦¦¦+¦¦¦¦+¦¦¦¦¦¦¦¦¦++¦¦¦   ¦¦¦   ¦¦¦   ¦¦¦¦¦+  ¦¦¦¦¦¦++
@echo     ¦¦¦     ¦¦¦   ¦¦¦¦¦¦+¦¦++¦¦¦¦¦+---+ ¦¦¦   ¦¦¦   ¦¦¦   ¦¦+--+  ¦¦+--¦¦+
@echo     +¦¦¦¦¦¦++¦¦¦¦¦¦++¦¦¦ +-+ ¦¦¦¦¦¦     +¦¦¦¦¦¦++   ¦¦¦   ¦¦¦¦¦¦¦+¦¦¦  ¦¦¦
@echo      +-----+ +-----+ +-+     +-++-+      +-----+    +-+   +------++-+  +-+
echo.
@echo    ========================================================================
echo.
echo.
if defined blockedList (
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   Successfully Added To Firewall   ' Black Green"
for %%a in ("!blockedList:|=" "!") do if not "%%~a"=="" echo - %%~a
echo.
)
if defined alreadyBlockedList (
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   Already Blocked App in Firewall   ' Black Yellow"
for %%a in ("!alreadyBlockedList:|=" "!") do if not "%%~a"=="" echo - %%~a
echo.
)
if not defined blockedList if not defined alreadyBlockedList (
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   WARNING   ' Black Yellow"
echo - No executables found or nothing was blocked.
echo.
)
echo.&echo %brandecho%&echo.&echo Press any key to Exit . . .&pause>nul&exit /b

:FirewallDisabled
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message '   WARNING   ' Black Yellow"
echo - Windows Firewall is disabled or another firewall is running.
echo - Skipping Firewall Block App.
echo.&echo %brandecho%&echo.&echo Press any key to Exit . . .&pause>nul&exit /b

:CheckAndAddToFirewall
setlocal
if "%~1"=="" endlocal & exit /b
reg query "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules" /s | findstr /I /C:"%~1" >nul 2>&1
if not errorlevel 1 (
endlocal
if defined alreadyBlockedList (set "alreadyBlockedList=!alreadyBlockedList!|%~2") else (set "alreadyBlockedList=%~2")
exit /b
)
netsh advfirewall firewall add rule name="%~2" dir=out program="%~1" action=block >nul 2>&1
if %errorlevel% equ 0 (
endlocal
if defined blockedList (set "blockedList=!blockedList!|%~2") else (set "blockedList=%~2")
) else (
endlocal
powershell -Command "function Show-Message(t,f,b)Write-Host t -ForegroundColor f -BackgroundColor b}; Show-Message 'Failed to block \"%~2\". Please run as Administrator.' White Red"
)
exit /b
