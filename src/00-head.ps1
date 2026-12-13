#requires -version 5.1
<#
    Absolute Computer - Blocker Firewall
    ---------------------------------------------------------------------------
    FILE INI DIHASILKAN OTOMATIS oleh build.ps1.
    Jangan edit file di folder dist\ - edit sumbernya di src\ lalu jalankan
    build.ps1 lagi.

    Cara pakai (PowerShell):
        irm <url-script> | iex
    ---------------------------------------------------------------------------
#>
[CmdletBinding()]
param(
    [string]$AppFolder,
    [switch]$Unblock,
    [switch]$DryRun,
    [switch]$NoElevate,
    [switch]$NoPause,
    [switch]$SkipHosts,
    [switch]$SkipFirewall
)

$script:AcSelfUrl   = '@@SELF_URL@@'
$script:AcMode      = 'block'
$script:AcBrand     = 'Absolute Computer'
$script:AcBrandUrl  = 'www.absolutecomputer.com'
$script:AcVersion   = '@@VERSION@@'
$script:AcLogFile   = $null
$script:AcBackups   = @{}

if ($env:ProgramData) {
    $script:AcRoot = Join-Path $env:ProgramData 'AbsoluteComputer\Blocker'
} else {
    $script:AcRoot = Join-Path $env:LOCALAPPDATA 'AbsoluteComputer\Blocker'
}
