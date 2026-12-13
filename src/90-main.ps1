# ===========================================================================
#  ENTRY POINT
# ===========================================================================

$script:AcExitCode = Invoke-AcMain

# `exit` hanya dipanggil kalau script berjalan sebagai file (powershell -File).
# Kalau dijalankan lewat "irm ... | iex", jangan exit supaya jendela PowerShell
# milik user tidak ikut tertutup.
if ($PSCommandPath) { exit $script:AcExitCode }
