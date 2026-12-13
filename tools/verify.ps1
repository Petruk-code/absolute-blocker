# ===========================================================================
#  VERIFY - cek file di dist\ sebelum dipublikasikan
#
#  1. Hanya ASCII (supaya aman di Windows PowerShell 5.1 + iex)
#  2. Tidak ada placeholder @@...@@ yang tersisa
#  3. Sintaks PowerShell valid (AST parser)
#  4. Menampilkan ukuran + SHA256
# ===========================================================================
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$distDir = Join-Path $root 'dist'

$files = @(Get-ChildItem -LiteralPath $distDir -Filter '*.ps1' -File | Sort-Object Name)
if ($files.Count -eq 0) {
    Write-Host '  [FAIL] Tidak ada file di dist\.' -ForegroundColor Red
    exit 1
}

$errors = 0

foreach ($file in $files) {
    $name = $file.Name
    $bytes = [IO.File]::ReadAllBytes($file.FullName)
    $text = [IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)

    $nonAscii = @()
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        if ($bytes[$i] -gt 127) { $nonAscii += $i; if ($nonAscii.Count -ge 5) { break } }
    }

    if ($nonAscii.Count -gt 0) {
        Write-Host ('  [FAIL] ' + $name + ' - karakter non-ASCII di offset ' + ($nonAscii -join ', ')) -ForegroundColor Red
        $errors++
    }

    if ($text -match '@@[A-Z_]+@@') {
        Write-Host ('  [FAIL] ' + $name + ' - placeholder belum diganti: ' + $Matches[0]) -ForegroundColor Red
        $errors++
    }

    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        Write-Host ('  [FAIL] ' + $name + ' - ' + $parseErrors.Count + ' error sintaks') -ForegroundColor Red
        foreach ($err in $parseErrors) {
            Write-Host ('         line ' + $err.Extent.StartLineNumber + ': ' + $err.Message) -ForegroundColor DarkRed
        }
        $errors++
    }

    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    $kb = [math]::Round($file.Length / 1KB, 1)
    Write-Host ('  [OK] ' + $name.PadRight(14) + ' ' + (($kb.ToString()) + ' KB').PadRight(9) + ' sha256=' + $hash.Substring(0, 16) + '...') -ForegroundColor Green
}

Write-Host ''
if ($errors -gt 0) {
    Write-Host ('  ' + $errors + ' masalah ditemukan.') -ForegroundColor Red
    exit 1
}
Write-Host '  Semua file valid.' -ForegroundColor Green
exit 0
