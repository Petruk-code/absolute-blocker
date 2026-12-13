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

$script:AcSelfUrl   = 'https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1'
$script:AcMode      = 'block'
$script:AcBrand     = 'Absolute Computer'
$script:AcBrandUrl  = 'www.absolutecomputer.com'
$script:AcVersion   = '1.0.0'
$script:AcLogFile   = $null
$script:AcBackups   = @{}

if ($env:ProgramData) {
    $script:AcRoot = Join-Path $env:ProgramData 'AbsoluteComputer\Blocker'
} else {
    $script:AcRoot = Join-Path $env:LOCALAPPDATA 'AbsoluteComputer\Blocker'
}

# ===========================================================================
#  CORE - fungsi bersama (dipakai semua file di dist\)
# ===========================================================================

function Write-AcLine {
    param(
        [Parameter(Position = 0)][AllowEmptyString()][string]$Text = '',
        [Parameter(Position = 1)][System.ConsoleColor]$Color = [System.ConsoleColor]::Gray
    )
    try {
        Write-Host $Text -ForegroundColor $Color
    } catch {
        Write-Output $Text
    }
    if ($script:AcLogFile) {
        try { [IO.File]::AppendAllText($script:AcLogFile, $Text + [Environment]::NewLine) } catch { }
    }
}

function Write-AcInfo { param([string]$Text = '') Write-AcLine ('  ' + $Text) Gray }
function Write-AcDim  { param([string]$Text = '') Write-AcLine ('  ' + $Text) DarkGray }
function Write-AcOk   { param([string]$Text = '') Write-AcLine ('    [OK]   ' + $Text) Green }
function Write-AcSkip { param([string]$Text = '') Write-AcLine ('    [SKIP] ' + $Text) DarkGray }
function Write-AcWarn { param([string]$Text = '') Write-AcLine ('    [WARN] ' + $Text) Yellow }
function Write-AcFail { param([string]$Text = '') Write-AcLine ('    [FAIL] ' + $Text) Red }

function Write-AcSection {
    param([string]$Text)
    Write-AcLine ''
    Write-AcLine ('  ' + $Text) Cyan
    Write-AcLine ('  ' + ('-' * 74)) DarkCyan
}

function Write-AcRule {
    Write-AcLine ('  ' + ('=' * 74)) DarkCyan
}

function Write-AcBanner {
    param([string]$Title, [string]$Subtitle)

    Write-AcLine ''
    Write-AcRule
    Write-AcLine ('     ' + 'A B S O L U T E   C O M P U T E R') White
    Write-AcLine ('     ' + $script:AcBrandUrl) DarkGray
    Write-AcRule
    Write-AcLine ''
    if ($Title) { Write-AcLine ('   ' + $Title) White }
    if ($Subtitle) { Write-AcLine ('   ' + $Subtitle) DarkGray }
    Write-AcLine ''
    Write-AcRule
}

function Test-AcAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-AcProductTitle {
    param($Target)
    return ('Block in Firewall - ' + $Target.Title)
}

function Get-AcGroupName {
    param($Target)
    return ('AbsoluteComputer Blocker - ' + $Target.Id)
}

function Get-AcParsedVersion {
    param([string]$Name)
    $matchesFound = [regex]::Matches($Name, '\d+(?:\.\d+){0,3}')
    if ($matchesFound.Count -eq 0) { return [version]'0.0.0.0' }
    $parts = @($matchesFound[$matchesFound.Count - 1].Value.Split('.'))
    while ($parts.Count -lt 4) { $parts += '0' }
    return [version]($parts[0..3] -join '.')
}

function Get-AcAppFolder {
    param($Target)

    if ($AppFolder) {
        if (Test-Path -LiteralPath $AppFolder -PathType Container) { return $AppFolder }
        Write-AcFail ('Folder tidak ditemukan: ' + $AppFolder)
        return $null
    }

    $roots = @()
    if ($env:ProgramFiles) { $roots += (Join-Path $env:ProgramFiles 'Computers and Structures') }
    if (${env:ProgramFiles(x86)}) { $roots += (Join-Path ${env:ProgramFiles(x86)} 'Computers and Structures') }

    $found = New-Object System.Collections.Generic.List[object]
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        foreach ($pattern in $Target.FolderPatterns) {
            $dirs = @(Get-ChildItem -LiteralPath $root -Directory -Filter $pattern -ErrorAction SilentlyContinue)
            foreach ($dir in $dirs) {
                $known = $false
                foreach ($item in $found) {
                    if ($item.FullName -eq $dir.FullName) { $known = $true; break }
                }
                if (-not $known) {
                    $found.Add([pscustomobject]@{
                        FullName = $dir.FullName
                        Version  = (Get-AcParsedVersion -Name $dir.Name)
                    })
                }
            }
        }
    }

    if ($found.Count -eq 0) { return $null }

    $sorted = @($found | Sort-Object -Property Version -Descending)
    if ($sorted.Count -gt 1) {
        Write-AcDim 'Folder terdeteksi:'
        foreach ($item in $sorted) { Write-AcDim ('  - ' + $item.FullName) }
        Write-AcDim ('Memakai versi terbaru: ' + $sorted[0].FullName)
    }
    return $sorted[0].FullName
}

function Get-AcExeList {
    param([string]$Folder, $Target)

    $excludes = New-Object System.Collections.Generic.List[string]
    foreach ($item in @('unins', 'uninstall', 'vc_redist', 'vcredist', 'dotnetfx')) { $excludes.Add($item) }
    foreach ($item in @($Target.ExcludeKeywords)) {
        if ($item) { $excludes.Add(([string]$item).ToLowerInvariant()) }
    }

    $list = New-Object System.Collections.Generic.List[string]
    $files = @(Get-ChildItem -LiteralPath $Folder -Recurse -Filter '*.exe' -File -ErrorAction SilentlyContinue |
        Sort-Object -Property FullName)
    foreach ($file in $files) {
        $base = $file.BaseName.ToLowerInvariant()
        $skip = $false
        foreach ($key in $excludes) {
            if ($base.Contains($key)) { $skip = $true; break }
        }
        if (-not $skip) { $list.Add($file.FullName) }
    }
    return $list.ToArray()
}

function Write-AcHostsLines {
    param([string]$Path, [string[]]$Lines)

    $item = Get-Item -LiteralPath $Path -ErrorAction Stop
    $wasReadOnly = $item.IsReadOnly
    if ($wasReadOnly) { $item.IsReadOnly = $false }
    try {
        $text = (($Lines -join "`r`n") + "`r`n")
        [IO.File]::WriteAllText($Path, $text, [System.Text.UTF8Encoding]::new($false))
    } finally {
        if ($wasReadOnly) {
            try { (Get-Item -LiteralPath $Path).IsReadOnly = $true } catch { }
        }
    }
}

function Get-AcHostsPath {
    return (Join-Path $env:windir 'System32\drivers\etc\hosts')
}

function Test-AcHostsLineForDomain {
    param([string]$Line, [string]$Domain)

    $escaped = [regex]::Escape($Domain)
    return ($Line -match ('(?i)^\s*(?:[0-9a-f.:]*)\s*' + $escaped + '\s*(?:#.*)?$'))
}

function Invoke-AcHostsBlock {
    param($Target, [string]$HostsPath)

    $path = $HostsPath
    if (-not $path) { $path = Get-AcHostsPath }
    if (-not (Test-Path -LiteralPath $path)) {
        Write-AcFail ('File hosts tidak ditemukan: ' + $path)
        return ([pscustomobject]@{ Added = 0; Skipped = 0; Failed = 1 })
    }

    $marker = '# Absolute Computer Blocker (' + $Target.Id + ')'
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($line in @([IO.File]::ReadAllLines($path))) { $lines.Add($line) }

    $added = 0
    $skipped = 0
    $failed = 0

    foreach ($domain in $Target.Domains) {
        $present = $false
        foreach ($line in $lines) {
            if (Test-AcHostsLineForDomain -Line $line -Domain $domain) { $present = $true; break }
        }

        if ($present) {
            $skipped++
            Write-AcSkip ($domain + ' - sudah diblokir')
            continue
        }

        if ($DryRun) {
            $added++
            Write-AcInfo ('[dry-run] 127.0.0.1 ' + $domain)
            continue
        }

        $lines.Add('127.0.0.1 ' + $domain + ' ' + $marker)
        $added++
        Write-AcOk ($domain + ' - diblokir')
    }

    if ($added -gt 0 -and -not $DryRun) {
        try {
            $backup = New-AcBackup -Path $path -Label 'hosts'
            if ($backup) { Write-AcDim ('Backup hosts: ' + $backup) }
            Write-AcHostsLines -Path $path -Lines $lines.ToArray()
            Clear-AcDnsCache
        } catch {
            $failed++
            Write-AcFail ('Gagal menulis hosts: ' + $_.Exception.Message)
        }
    }

    return ([pscustomobject]@{ Added = $added; Skipped = $skipped; Failed = $failed })
}

function Invoke-AcHostsUnblock {
    param($Target, [string]$HostsPath)

    $path = $HostsPath
    if (-not $path) { $path = Get-AcHostsPath }
    if (-not (Test-Path -LiteralPath $path)) {
        Write-AcSkip 'File hosts tidak ditemukan.'
        return ([pscustomobject]@{ Removed = 0; Failed = 0 })
    }

    $marker = '# Absolute Computer Blocker (' + $Target.Id + ')'
    $kept = New-Object System.Collections.Generic.List[string]
    $removed = 0
    $blank = 0

    foreach ($line in @([IO.File]::ReadAllLines($path))) {
        $isOurs = $false
        if ($line.Contains($marker)) {
            $isOurs = $true
        } elseif ($line -match '(?i)^\s*(?:127\.0\.0\.1|0\.0\.0\.0)\s+') {
            foreach ($domain in $Target.Domains) {
                if (Test-AcHostsLineForDomain -Line $line -Domain $domain) { $isOurs = $true; break }
            }
        } elseif ($line.Trim() -eq '') {
            $blank++
        }

        if ($isOurs) {
            $removed++
            continue
        }
        $kept.Add($line)
    }

    if ($removed -eq 0) {
        Write-AcSkip 'Tidak ada entri hosts untuk produk ini.'
        return ([pscustomobject]@{ Removed = 0; Failed = 0 })
    }

    if ($DryRun) {
        Write-AcInfo ('[dry-run] hapus ' + $removed + ' baris hosts')
        return ([pscustomobject]@{ Removed = $removed; Failed = 0 })
    }

    try {
        $backup = New-AcBackup -Path $path -Label 'hosts'
        if ($backup) { Write-AcDim ('Backup hosts: ' + $backup) }
        Write-AcHostsLines -Path $path -Lines $kept.ToArray()
        Clear-AcDnsCache
        Write-AcOk ('Dihapus ' + $removed + ' baris hosts')
        return ([pscustomobject]@{ Removed = $removed; Failed = 0 })
    } catch {
        Write-AcFail ('Gagal menulis hosts: ' + $_.Exception.Message)
        return ([pscustomobject]@{ Removed = 0; Failed = 1 })
    }
}

function Clear-AcDnsCache {
    try {
        & "$env:windir\System32\ipconfig.exe" /flushdns *> $null
    } catch { }
}

function New-AcBackup {
    param([string]$Path, [string]$Label)

    $key = $Label + '|' + $Path
    if ($script:AcBackups.ContainsKey($key)) { return $null }

    $dir = Join-Path $script:AcRoot 'backups'
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $name = $Label + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    $dest = Join-Path $dir ($name + '.bak')
    if (Test-Path -LiteralPath $dest) {
        $dest = Join-Path $dir ($name + '-' + $script:AcBackups.Count + '.bak')
    }
    Copy-Item -LiteralPath $Path -Destination $dest -Force -ErrorAction Stop
    $script:AcBackups[$key] = $dest
    return $dest
}

function Initialize-AcLog {
    param([string]$Id)

    try {
        $dir = Join-Path $script:AcRoot 'logs'
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        $name = 'block-' + $Id + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log'
        $script:AcLogFile = Join-Path $dir $name
        $head = 'Absolute Computer Blocker v' + $script:AcVersion + ' - ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        [IO.File]::WriteAllText($script:AcLogFile, $head + [Environment]::NewLine + ('=' * 74) + [Environment]::NewLine)
    } catch {
        $script:AcLogFile = $null
    }
}

function Get-AcForwardArgs {
    $list = New-Object System.Collections.Generic.List[string]
    if ($Unblock) { $list.Add('-Unblock') }
    if ($DryRun) { $list.Add('-DryRun') }
    if ($NoPause) { $list.Add('-NoPause') }
    if ($SkipHosts) { $list.Add('-SkipHosts') }
    if ($SkipFirewall) { $list.Add('-SkipFirewall') }
    if ($AppFolder) {
        $list.Add('-AppFolder')
        $list.Add('"' + $AppFolder + '"')
    }
    return $list.ToArray()
}

function Invoke-AcSelfElevation {
    param([string[]]$ForwardArgs)

    if (-not $script:AcSelfUrl -or $script:AcSelfUrl -like '*@@*') {
        Write-AcFail 'URL script tidak diketahui, tidak bisa meminta Administrator otomatis.'
        Write-AcDim 'Jalankan PowerShell sebagai Administrator lalu ulangi perintahnya.'
        return 4
    }

    $target = $null
    foreach ($item in @($script:AcTargets)) { $target = $item; break }
    if ($target) {
        Write-AcSection 'Meminta akses Administrator'
        if ($Unblock -or $script:AcMode -eq 'unblock') {
            if (@($script:AcTargets).Count -gt 1) {
                Write-AcInfo 'Mode   : buka blokir (semua produk)'
            } else {
                Write-AcInfo ('Mode   : buka blokir - ' + $target.Title)
            }
        } else {
            Write-AcInfo ('Produk : ' + $target.Title)
        }
    }

    Write-AcInfo 'Script akan diunduh ulang dan dijalankan di jendela Administrator...'
    Write-AcInfo 'Tunggu sampai jendela baru selesai, jangan tutup dulu.'
    Write-AcLine ''

    try {
        $text = Invoke-RestMethod -Uri $script:AcSelfUrl -TimeoutSec 30
    } catch {
        Write-AcFail ('Gagal mengunduh ulang script: ' + $_.Exception.Message)
        Write-AcDim ('URL: ' + $script:AcSelfUrl)
        return 4
    }

    if (-not $text -or $text.Trim().Length -lt 50) {
        Write-AcFail 'Isi script tidak valid (kosong atau terpotong).'
        return 4
    }

    $dir = Join-Path ([IO.Path]::GetTempPath()) 'AbsoluteComputer-Blocker'
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $file = Join-Path $dir ('ac-blocker-' + (Get-Date -Format 'yyyyMMddHHmmss') + '.ps1')
    [IO.File]::WriteAllText($file, $text, [System.Text.UTF8Encoding]::new($true))

    $shell = (Get-Process -Id $PID).Path
    $argLine = '-NoProfile -ExecutionPolicy Bypass -NoLogo -File "' + $file + '" -NoElevate'
    if ($ForwardArgs -and $ForwardArgs.Count -gt 0) {
        $argLine = $argLine + ' ' + ($ForwardArgs -join ' ')
    }

    try {
        $proc = Start-Process -FilePath $shell -Verb RunAs -ArgumentList $argLine -Wait -PassThru
        $code = 0
        if ($proc) { $code = $proc.ExitCode }
        Write-AcLine ''
        Write-AcInfo ('Jendela Administrator selesai (exit code: ' + $code + ').')
        return $code
    } catch {
        Write-AcFail 'Akses Administrator ditolak atau dibatalkan.'
        return 4
    }
}

function Test-AcFirewallAvailable {
    return [bool](Get-Command -Name 'New-NetFirewallRule' -ErrorAction SilentlyContinue)
}

function Invoke-AcFirewallBlock {
    param($Target, [string]$Folder)

    $result = [pscustomobject]@{
        Exes    = 0
        Added   = 0
        Existing = 0
        Failed  = 0
    }

    if (-not (Test-AcFirewallAvailable)) {
        Write-AcFail 'Cmdlet firewall tidak tersedia (butuh Windows 8 / Server 2012 atau lebih baru).'
        $result.Failed++
        return $result
    }

    $disabled = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { -not $_.Enabled })
    if ($disabled.Count -gt 0) {
        $names = ($disabled | ForEach-Object { $_.Name }) -join ', '
        Write-AcWarn ('Profil firewall nonaktif: ' + $names)
        Write-AcDim 'Rule tetap dibuat, tapi baru berlaku setelah firewall Windows dinyalakan.'
    }

    $group = Get-AcGroupName -Target $Target
    $existing = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($rule in @(Get-NetFirewallRule -Group $group -ErrorAction SilentlyContinue)) {
        [void]$existing.Add($rule.DisplayName)
    }

    $exes = @(Get-AcExeList -Folder $Folder -Target $Target)
    $result.Exes = $exes.Count

    if ($exes.Count -eq 0) {
        Write-AcWarn 'Tidak ada file .exe di folder instalasi.'
        return $result
    }

    foreach ($exe in $exes) {
        $leaf = Split-Path -Leaf $exe
        $addedForExe = 0

        foreach ($direction in $Target.Directions) {
            $display = 'AC Block ' + $Target.Id + ' - ' + $leaf + ' (' + $direction + ')'
            if ($existing.Contains($display)) { continue }

            if ($DryRun) {
                Write-AcInfo ('[dry-run] ' + $display)
                $addedForExe++
                continue
            }

            try {
                New-NetFirewallRule `
                    -DisplayName $display `
                    -Description ('Diblokir oleh Absolute Computer Blocker - ' + $script:AcBrandUrl) `
                    -Group $group `
                    -Direction $direction `
                    -Program $exe `
                    -Action Block `
                    -Profile Any `
                    -Enabled True `
                    -ErrorAction Stop | Out-Null
                [void]$existing.Add($display)
                $addedForExe++
            } catch {
                $result.Failed++
                Write-AcFail ($leaf + ' (' + $direction + ') - ' + $_.Exception.Message)
            }
        }

        if ($addedForExe -gt 0) {
            $result.Added += $addedForExe
            if ($DryRun) {
                Write-AcInfo ('[dry-run] ' + $leaf + ' akan diblokir')
            } else {
                Write-AcOk ($leaf + ' - diblokir')
            }
        } else {
            $result.Existing++
            Write-AcSkip ($leaf + ' - sudah diblokir')
        }
    }

    return $result
}

function Invoke-AcFirewallUnblock {
    param($Target)

    $result = [pscustomobject]@{ Removed = 0; Failed = 0 }

    if (-not (Test-AcFirewallAvailable)) {
        Write-AcFail 'Cmdlet firewall tidak tersedia.'
        $result.Failed++
        return $result
    }

    $group = Get-AcGroupName -Target $Target
    $rules = @(Get-NetFirewallRule -Group $group -ErrorAction SilentlyContinue)
    if ($rules.Count -eq 0) {
        Write-AcSkip 'Tidak ada rule firewall untuk produk ini.'
        return $result
    }

    if ($DryRun) {
        Write-AcInfo ('[dry-run] hapus ' + $rules.Count + ' rule firewall')
        $result.Removed = $rules.Count
        return $result
    }

    try {
        $rules | Remove-NetFirewallRule -ErrorAction Stop
        $result.Removed = $rules.Count
        Write-AcOk ('Dihapus ' + $rules.Count + ' rule firewall')
    } catch {
        $result.Failed++
        Write-AcFail ('Gagal menghapus rule: ' + $_.Exception.Message)
    }
    return $result
}

function Write-AcResultBox {
    param([System.Collections.IDictionary]$Rows, [string]$Title)

    Write-AcLine ''
    Write-AcRule
    if ($Title) { Write-AcLine ('   ' + $Title) White }
    Write-AcRule
    foreach ($key in $Rows.Keys) {
        $value = [string]$Rows[$key]
        Write-AcLine ('   ' + $key.PadRight(18) + ': ' + $value) Gray
    }
    Write-AcRule
}

function Write-AcUnblockHint {
    if (-not $script:AcSelfUrl) { return }
    if ($script:AcSelfUrl -notmatch '/[^/]+\.ps1$') { return }
    $url = $script:AcSelfUrl -replace '[^/]+$', 'unblock.ps1'
    Write-AcLine ''
    Write-AcDim ('  Batalkan blokir : irm ' + $url + ' | iex')
}

function Invoke-AcBlock {
    param($Target, [string]$Folder)

    Write-AcBanner -Title (Get-AcProductTitle -Target $Target) `
                   -Subtitle 'Blokir lisensi online (Windows Firewall + hosts file)'

    Write-AcSection 'Produk'
    Write-AcInfo ('Nama     : ' + $Target.Title)
    Write-AcInfo ('Folder   : ' + $Folder)
    Write-AcInfo ('Sumber   : ' + $Target.Source)
    if ($DryRun) { Write-AcWarn 'Mode DRY-RUN - tidak ada perubahan yang disimpan.' }
    Write-AcLine ''

    $firewall = $null
    $hosts = $null

    Write-AcSection '1. Windows Firewall'
    if ($SkipFirewall) {
        Write-AcSkip 'Dilewati karena -SkipFirewall.'
    } else {
        $firewall = Invoke-AcFirewallBlock -Target $Target -Folder $Folder
    }

    Write-AcSection '2. File hosts'
    if ($SkipHosts) {
        Write-AcSkip 'Dilewati karena -SkipHosts.'
    } else {
        $hosts = Invoke-AcHostsBlock -Target $Target
    }

    $rows = [ordered]@{}
    if ($firewall) {
        $rows['Exe ditemukan'] = $firewall.Exes
        $rows['Rule dibuat'] = $firewall.Added
        $rows['Sudah ada'] = $firewall.Existing
    }
    if ($hosts) {
        $rows['Hosts diblokir'] = $hosts.Added
        $rows['Hosts sudah ada'] = $hosts.Skipped
    }
    if ($firewall -and $hosts) {
        $rows['Gagal'] = ($firewall.Failed + $hosts.Failed)
    } elseif ($firewall) {
        $rows['Gagal'] = $firewall.Failed
    } elseif ($hosts) {
        $rows['Gagal'] = $hosts.Failed
    }
    if ($script:AcLogFile) { $rows['Log'] = $script:AcLogFile }

    Write-AcResultBox -Rows $rows -Title 'Ringkasan'

    $failed = 0
    if ($firewall) { $failed += $firewall.Failed }
    if ($hosts) { $failed += $hosts.Failed }

    Write-AcLine ''
    if ($failed -gt 0) {
        Write-AcWarn 'Selesai dengan beberapa kegagalan. Lihat baris [FAIL] di atas.'
    } else {
        Write-AcLine '   Selesai. Lisensi online diblokir untuk aplikasi ini.' Green
    }
    Write-AcUnblockHint
    Write-AcLine ''

    if ($failed -gt 0) { return 6 }
    return 0
}

function Invoke-AcUnblock {
    param($Targets)

    Write-AcBanner -Title 'Hapus Blokir Firewall' -Subtitle 'Membatalkan blokir Absolute Computer Blocker'
    if ($DryRun) { Write-AcWarn 'Mode DRY-RUN - tidak ada perubahan yang disimpan.' }

    $totalFirewall = 0
    $totalHosts = 0
    $failed = 0

    foreach ($target in @($Targets)) {
        Write-AcSection ('Produk: ' + $target.Title)

        $firewall = Invoke-AcFirewallUnblock -Target $target
        $hosts = Invoke-AcHostsUnblock -Target $target

        $totalFirewall += $firewall.Removed
        $totalHosts += $hosts.Removed
        $failed += ($firewall.Failed + $hosts.Failed)
    }

    $rows = [ordered]@{
        'Rule dihapus' = $totalFirewall
        'Hosts dihapus' = $totalHosts
        'Gagal' = $failed
    }
    if ($script:AcLogFile) { $rows['Log'] = $script:AcLogFile }
    Write-AcResultBox -Rows $rows -Title 'Ringkasan'

    Write-AcLine ''
    if ($failed -gt 0) {
        Write-AcWarn 'Selesai dengan beberapa kegagalan.'
    } else {
        Write-AcLine '   Selesai. Blokir sudah dihapus dan cache DNS dibersihkan.' Green
    }
    Write-AcLine ''

    if ($failed -gt 0) { return 6 }
    return 0
}

function Invoke-AcMain {
    $targets = @($script:AcTargets)
    $doUnblock = ($Unblock -or $script:AcMode -eq 'unblock')

    if ($doUnblock) {
        $bannerTarget = $null
    } else {
        $bannerTarget = $targets[0]
    }

    if (-not $doUnblock -and -not $bannerTarget) {
        Write-AcFail 'Konfigurasi produk tidak ditemukan.'
        return 1
    }

    if (-not (Test-AcAdmin)) {
        if ($NoElevate) {
            Write-AcBanner -Title 'Butuh akses Administrator' -Subtitle $script:AcBrand
            Write-AcFail 'Script ini membutuhkan hak Administrator.'
            Write-AcDim 'Buka PowerShell sebagai Administrator, lalu jalankan ulang perintahnya.'
            return 4
        }
        if ($doUnblock) {
            Write-AcBanner -Title 'Hapus Blokir Firewall' -Subtitle 'Membatalkan blokir Absolute Computer Blocker'
        } else {
            Write-AcBanner -Title (Get-AcProductTitle -Target $bannerTarget) `
                           -Subtitle 'Blokir lisensi online (Windows Firewall + hosts file)'
        }
        return (Invoke-AcSelfElevation -ForwardArgs (Get-AcForwardArgs))
    }

    $logId = 'all'
    if (-not $doUnblock) { $logId = $bannerTarget.Id }
    Initialize-AcLog -Id $logId

    if ($doUnblock) {
        return (Invoke-AcUnblock -Targets $targets)
    }

    Write-AcBanner -Title (Get-AcProductTitle -Target $bannerTarget) `
                   -Subtitle 'Blokir lisensi online (Windows Firewall + hosts file)'

    $folder = Get-AcAppFolder -Target $bannerTarget
    if (-not $folder) {
        Write-AcFail ('Folder instalasi tidak ditemukan untuk ' + $bannerTarget.Title + '.')
        Write-AcDim 'Pastikan aplikasi sudah terpasang, atau tentukan folder manual dengan:'
        Write-AcDim ('  ' + $bannerTarget.Id + '.ps1 -AppFolder "C:\Program Files\..."')
        return 3
    }

    return (Invoke-AcBlock -Target $bannerTarget -Folder $folder)
}

# ===========================================================================
#  KATALOG PRODUK
#  Satu tempat untuk mengatur semua yang perlu diblokir.
#  Setelah diubah, jalankan:  pwsh -File build.ps1
# ===========================================================================

$AcCatalog = @{
    sap2000 = @{
        Id             = 'sap2000'
        ShortName      = 'SAP2000'
        Title          = 'CSI SAP2000'
        Source         = 'CSi license server (csiamerica.com)'
        FolderPatterns = @('SAP2000 *', 'SAP2000')
        ExcludeKeywords = @()
        Domains        = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions     = @('Outbound', 'Inbound')
    }

    etabs = @{
        Id             = 'etabs'
        ShortName      = 'ETABS'
        Title          = 'CSI ETABS'
        Source         = 'CSi license server (csiamerica.com)'
        FolderPatterns = @('ETABS *', 'ETABS')
        ExcludeKeywords = @()
        Domains        = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions     = @('Outbound', 'Inbound')
    }
}

$script:AcMode = 'unblock'
$script:AcTargets = @($AcCatalog.sap2000, $AcCatalog.etabs)
# ===========================================================================
#  ENTRY POINT
# ===========================================================================

$script:AcExitCode = Invoke-AcMain

# `exit` hanya dipanggil kalau script berjalan sebagai file (powershell -File).
# Kalau dijalankan lewat "irm ... | iex", jangan exit supaya jendela PowerShell
# milik user tidak ikut tertutup.
if ($PSCommandPath) { exit $script:AcExitCode }
