# ===========================================================================
#  BUILD - menggabungkan src\ menjadi file tunggal di dist\
#
#  Pemakaian:
#    pwsh -File build.ps1
#    pwsh -File build.ps1 -BaseUrl https://blok.absolutecomputer.com
#
#  -BaseUrl dipakai kalau script akan disajikan lewat domain sendiri
#  (Cloudflare Worker / reverse proxy). Tanpa -BaseUrl, URL memakai
#  raw.githubusercontent.com sesuai config.json.
# ===========================================================================
[CmdletBinding()]
param(
    [string]$BaseUrl,
    [switch]$SkipVerify
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$config = Get-Content -LiteralPath (Join-Path $root 'config.json') -Raw | ConvertFrom-Json
$head = Get-Content -LiteralPath (Join-Path $root 'src\00-head.ps1') -Raw
$core = Get-Content -LiteralPath (Join-Path $root 'src\10-core.ps1') -Raw
$catalog = Get-Content -LiteralPath (Join-Path $root 'src\20-catalog.ps1') -Raw
$main = Get-Content -LiteralPath (Join-Path $root 'src\90-main.ps1') -Raw

$base = $BaseUrl
if (-not $base) { $base = [string]$config.baseUrl }
$base = $base.Trim().TrimEnd('/')

$distDir = Join-Path $root 'dist'
if (-not (Test-Path -LiteralPath $distDir)) {
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
}

$utf8 = [System.Text.UTF8Encoding]::new($false)
$built = New-Object System.Collections.Generic.List[object]

foreach ($target in $config.targets) {
    if ($base) {
        $url = $base + '/' + $target.file
    } else {
        $url = 'https://raw.githubusercontent.com/' + $config.owner + '/' + $config.repo + '/' + $config.branch + '/dist/' + $target.file
    }

    $lines = New-Object System.Collections.Generic.List[string]
    if ($target.mode -eq 'unblock') { $lines.Add("`$script:AcMode = 'unblock'") }
    $refs = @($target.products | ForEach-Object { '$AcCatalog.' + $_ }) -join ', '
    $lines.Add("`$script:AcTargets = @($refs)")

    $body = $head.Replace('@@SELF_URL@@', $url).Replace('@@VERSION@@', [string]$config.version)
    $body = $body + "`n" + $core + "`n" + $catalog + "`n" + ($lines -join "`n") + "`n" + $main

    if ([regex]::IsMatch($body, '[^\x00-\x7F]')) {
        throw ('File ' + $target.file + ' mengandung karakter non-ASCII. Hapus dulu karakter tersebut.')
    }

    $outFile = Join-Path $distDir $target.file
    [IO.File]::WriteAllText($outFile, $body, $utf8)
    $built.Add([pscustomobject]@{ File = $target.file; Url = $url; Path = $outFile })
    Write-Host ('  [OK] dist\' + $target.file) -ForegroundColor Green
}

Write-Host ''
Write-Host '  URL pemakaian:' -ForegroundColor Cyan
foreach ($item in $built) {
    Write-Host ('    irm ' + $item.Url + ' | iex') -ForegroundColor Gray
}
Write-Host ''

if (-not $SkipVerify) {
    & (Join-Path $root 'tools\verify.ps1')
    if ($LASTEXITCODE -ne 0) {
        Write-Host '  Verifikasi GAGAL.' -ForegroundColor Red
        exit 1
    }
}

Write-Host '  Build selesai.' -ForegroundColor Green
