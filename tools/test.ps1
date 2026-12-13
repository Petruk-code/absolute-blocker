# ===========================================================================
#  TEST - uji cepat logika inti tanpa mengubah firewall / hosts asli
#
#    pwsh -File tools\test.ps1
#
#  Semua uji memakai folder dan file hosts tiruan di folder temp.
# ===========================================================================
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

. (Join-Path $root 'src\00-head.ps1')
. (Join-Path $root 'src\10-core.ps1')
. (Join-Path $root 'src\20-catalog.ps1')

$script:AcTargets = @($AcCatalog.sap2000)

# Jangan sentuh DNS asli saat uji.
function Clear-AcDnsCache { }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('ac-test-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
$script:AcRoot = Join-Path $tmp 'root'

$script:PassCount = 0
$script:FailCount = 0

function Test-Case {
    param([string]$Name, [scriptblock]$Body)
    try {
        & $Body
        $script:PassCount++
        Write-Host ('  [PASS] ' + $Name) -ForegroundColor Green
    } catch {
        $script:FailCount++
        Write-Host ('  [FAIL] ' + $Name) -ForegroundColor Red
        Write-Host ('         ' + $_.Exception.Message) -ForegroundColor DarkRed
    }
}

function Should-Be {
    param($Actual, $Expected, [string]$Label = 'value')
    if ([string]$Actual -ne [string]$Expected) {
        throw ($Label + ': expected [' + $Expected + '] tapi dapat [' + $Actual + ']')
    }
}

Write-Host ''
Write-Host '  TEST - Absolute Computer Blocker' -ForegroundColor Cyan
Write-Host '  --------------------------------' -ForegroundColor DarkCyan

Test-Case 'Get-AcParsedVersion membaca versi terakhir' {
    Should-Be (Get-AcParsedVersion -Name 'SAP2000 27') '27.0.0.0' 'SAP2000 27'
    Should-Be (Get-AcParsedVersion -Name 'SAP2000 26') '26.0.0.0' 'SAP2000 26'
    Should-Be (Get-AcParsedVersion -Name 'ETABS 23') '23.0.0.0' 'ETABS 23'
    Should-Be (Get-AcParsedVersion -Name 'ETABS 21.0.1') '21.0.1.0' 'ETABS 21.0.1'
    Should-Be (Get-AcParsedVersion -Name 'Tanpa Versi') '0.0.0.0' 'tanpa versi'
}

Test-Case 'Get-AcGroupName memakai Id produk' {
    Should-Be (Get-AcGroupName -Target $AcCatalog.sap2000) 'AbsoluteComputer Blocker - sap2000' 'group'
}

Test-Case 'Get-AcExeList menyaring installer' {
    $app = Join-Path $tmp 'app'
    New-Item -ItemType Directory -Path (Join-Path $app 'sub') -Force | Out-Null
    'x' | Set-Content -LiteralPath (Join-Path $app 'SAP2000.exe')
    'x' | Set-Content -LiteralPath (Join-Path $app 'sub\CSiLicense.exe')
    'x' | Set-Content -LiteralPath (Join-Path $app 'unins000.exe')
    'x' | Set-Content -LiteralPath (Join-Path $app 'vcredist_x64.exe')
    'x' | Set-Content -LiteralPath (Join-Path $app 'catatan.txt')

    $list = @(Get-AcExeList -Folder $app -Target $AcCatalog.sap2000)
    Should-Be $list.Count 2 'jumlah exe'
    $names = ($list | ForEach-Object { Split-Path -Leaf $_ }) -join ';'
    Should-Be $names 'SAP2000.exe;CSiLicense.exe' 'daftar exe'
}

Test-Case 'Get-AcAppFolders mendukung banyak folder + ExtraFolders' {
    $base = Join-Path $tmp 'pf'
    $null = New-Item -ItemType Directory -Path (Join-Path $base 'Adobe\Adobe Photoshop 2024') -Force
    $null = New-Item -ItemType Directory -Path (Join-Path $base 'Adobe\Adobe Illustrator 2024') -Force
    $extra = Join-Path $tmp 'gc'
    $null = New-Item -ItemType Directory -Path $extra -Force

    $target = @{
        Id             = 'adobe'
        Roots          = @((Join-Path $base 'Adobe'))
        FolderPatterns = @('Adobe *')
        ExtraFolders   = @($extra)
        AllFolders     = $true
        ExcludeKeywords = @()
    }
    $folders = @(Get-AcAppFolders -Target $target)
    Should-Be $folders.Count 3 'semua folder'
    Should-Be ($folders -join ';').Contains('Adobe Photoshop 2024') $true 'photoshop'
    Should-Be ($folders -join ';').Contains('gc') $true 'extra folder'
}

Test-Case 'Get-AcAppFolders hanya versi terbaru kalau AllFolders=false' {
    $root = Join-Path $tmp 'csi\Computers and Structures'
    $null = New-Item -ItemType Directory -Path (Join-Path $root 'SAP2000 26') -Force
    $null = New-Item -ItemType Directory -Path (Join-Path $root 'SAP2000 27') -Force

    $target = @{
        Id             = 'sap2000'
        Roots          = @($root)
        FolderPatterns = @('SAP2000 *')
        ExtraFolders   = @()
        AllFolders     = $false
        ExcludeKeywords = @()
    }
    $folders = @(Get-AcAppFolders -Target $target)
    Should-Be $folders.Count 1 'satu folder'
    Should-Be (Split-Path -Leaf $folders[0]) 'SAP2000 27' 'versi terbaru'
}

Test-Case 'Folder tidak ada menghasilkan daftar kosong' {
    $target = @{
        Roots          = @((Join-Path $tmp 'tidak-ada'))
        FolderPatterns = @('*')
        ExtraFolders   = @()
        AllFolders     = $true
    }
    $got = @(Get-AcAppFolders -Target $target)
    Should-Be $got.Count 0 'kosong'
}

Test-Case 'Katalog semua produk punya field wajib' {
    foreach ($key in $AcCatalog.Keys) {
        $p = $AcCatalog[$key]
        foreach ($field in @('Id', 'Title', 'Source', 'Roots', 'FolderPatterns', 'Domains', 'Directions')) {
            if (-not $p.ContainsKey($field)) { throw ($key + ' tidak punya field ' + $field) }
        }
        Should-Be $p.Id $key ('Id ' + $key)
        if (@($p.Domains).Count -eq 0) { throw ($key + ' tidak punya domain') }
        if (@($p.FolderPatterns).Count -eq 0) { throw ($key + ' tidak punya FolderPatterns') }
    }
}

Test-Case 'Test-AcHostsLineForDomain akurat' {
    Should-Be (Test-AcHostsLineForDomain -Line '127.0.0.1 license.csiamerica.com' -Domain 'license.csiamerica.com') $true 'plain'
    Should-Be (Test-AcHostsLineForDomain -Line '127.0.0.1 license.csiamerica.com # Absolute Computer Blocker (sap2000)' -Domain 'license.csiamerica.com') $true 'dengan komentar'
    Should-Be (Test-AcHostsLineForDomain -Line '  0.0.0.0 activation.csiamerica.com' -Domain 'activation.csiamerica.com') $true '0.0.0.0 + spasi'
    Should-Be (Test-AcHostsLineForDomain -Line '# 127.0.0.1 license.csiamerica.com' -Domain 'license.csiamerica.com') $false 'dikomentari'
    Should-Be (Test-AcHostsLineForDomain -Line '127.0.0.1 other.com' -Domain 'license.csiamerica.com') $false 'domain lain'
}

Test-Case 'Blokir lalu buka hosts (round-trip)' {
    $hosts = Join-Path $tmp 'hosts'
    $original = @(
        '# hosts tiruan'
        '127.0.0.1 localhost'
        ''
    )
    [IO.File]::WriteAllText($hosts, (($original -join "`r`n") + "`r`n"), [System.Text.UTF8Encoding]::new($false))

    $block = Invoke-AcHostsBlock -Target $AcCatalog.etabs -HostsPath $hosts
    Should-Be $block.Added 3 'hosts ditambahkan'
    Should-Be $block.Skipped 0 'hosts dilewati'
    Should-Be $block.Failed 0 'hosts gagal'

    $text = [IO.File]::ReadAllText($hosts)
    Should-Be ($text.Contains('127.0.0.1 license.csiamerica.com # Absolute Computer Blocker (etabs)')) $true 'baris marker'

    $again = Invoke-AcHostsBlock -Target $AcCatalog.etabs -HostsPath $hosts
    Should-Be $again.Added 0 'tidak dobel'
    Should-Be $again.Skipped 3 'terdeteksi sudah ada'

    $unblock = Invoke-AcHostsUnblock -Target $AcCatalog.etabs -HostsPath $hosts
    Should-Be $unblock.Removed 3 'baris dihapus'

    $after = [IO.File]::ReadAllText($hosts)
    Should-Be ($after.Contains('csiamerica.com')) $false 'domain sudah hilang'
    Should-Be ($after.Contains('127.0.0.1 localhost')) $true 'entri lain aman'

    $backups = @(Get-ChildItem -LiteralPath (Join-Path $script:AcRoot 'backups') -Filter '*.bak' -ErrorAction SilentlyContinue)
    Should-Be ($backups.Count -gt 0) $true 'backup dibuat'
}

Test-Case 'Unblock menghapus entri hosts tanpa marker' {
    $hosts = Join-Path $tmp 'hosts-unmarked'
    [IO.File]::WriteAllText($hosts, "127.0.0.1 license.csiamerica.com`r`n127.0.0.1 localhost`r`n", [System.Text.UTF8Encoding]::new($false))

    $unblock = Invoke-AcHostsUnblock -Target $AcCatalog.sap2000 -HostsPath $hosts
    Should-Be $unblock.Removed 1 'baris tanpa marker dihapus'
    $after = [IO.File]::ReadAllText($hosts)
    Should-Be ($after.Contains('csiamerica.com')) $false 'domain hilang'
    Should-Be ($after.Contains('localhost')) $true 'localhost tetap'
}

Test-Case 'Invoke-AcBlock mode dry-run tidak mengubah apa pun' {
    $app = Join-Path $tmp 'app-dry'
    New-Item -ItemType Directory -Path $app -Force | Out-Null
    'x' | Set-Content -LiteralPath (Join-Path $app 'SAP2000.exe')

    $DryRun = $true
    $hostsBefore = [IO.File]::ReadAllText((Get-AcHostsPath))

    $code = Invoke-AcBlock -Target $AcCatalog.sap2000 -Folders @($app)
    Should-Be $code 0 'exit code'
    Should-Be ([IO.File]::ReadAllText((Get-AcHostsPath))) $hostsBefore 'hosts asli tidak berubah'
}

Test-Case 'Script dist berhenti dengan rapi (exit code jelas)' {
    $dist = Join-Path $root 'dist\sap2000.ps1'
    if (-not (Test-Path -LiteralPath $dist)) { throw 'dist\sap2000.ps1 belum dibuild (jalankan build.ps1).' }

    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin) {
        # Runner/CI biasanya sudah Administrator dan tidak punya SAP2000,
        # jadi yang diuji adalah jalur "folder tidak ditemukan" (exit 3).
        $expected = 3
    } else {
        $expected = 4
    }

    $out = & pwsh -NoProfile -ExecutionPolicy Bypass -File $dist -NoElevate 2>&1
    $code = $LASTEXITCODE
    Should-Be $code $expected 'exit code (admin=' + $isAdmin + ')'
}

Test-Case 'Kode dist aman dipanggil lewat iex (tidak menutup sesi)' {
    $dist = Join-Path $root 'dist\sap2000.ps1'
    $cmd = "`$c = Get-Content -Raw -LiteralPath '" + $dist + "'; & ([scriptblock]::Create(`$c)) -NoElevate; Write-Output 'STILL_ALIVE'"
    $out = & pwsh -NoProfile -Command $cmd 2>&1
    $text = ($out | Out-String)
    Should-Be ($text.Contains('STILL_ALIVE')) $true 'sesi tetap hidup setelah iex'
}

Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ''
if ($script:FailCount -gt 0) {
    Write-Host ('  ' + $script:PassCount + ' lulus, ' + $script:FailCount + ' gagal.') -ForegroundColor Red
    exit 1
}
Write-Host ('  ' + $script:PassCount + ' test lulus.') -ForegroundColor Green
exit 0
