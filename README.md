# Absolute Computer - Blocker Firewall

Blokir lisensi/aktivasi online **CSI SAP2000** dan **CSI ETABS** lewat Windows
Firewall + file hosts, dijalankan sekali dari PowerShell:

```powershell
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/sap2000.ps1 | iex
```

| Produk       | Perintah                                                                                  |
| ------------ | ----------------------------------------------------------------------------------------- |
| **SAP2000**  | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/sap2000.ps1 \| iex` |
| **ETABS**    | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/etabs.ps1 \| iex`   |
| **CorelDRAW** | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/corel.ps1 \| iex`   |
| **Adobe**    | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/adobe.ps1 \| iex`   |
| **Autodesk** | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/autodesk.ps1 \| iex` |
| **Buka blokir semua** | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1 \| iex` |

Cakupan tiap produk:

- **SAP2000 / ETABS** - versi terbaru saja (`SAP2000 *`, `ETABS *`).
- **CorelDRAW** - semua folder `C:\Program Files\Corel\Corel*` (64 & 32 bit).
- **Adobe** - semua `C:\Program Files\Adobe\Adobe *` + `AdobeGCClient` di Common Files.
- **Autodesk** - semua `...\Autodesk\*` + `Common Files\Autodesk Shared` (termasuk
  `AdskLicensingAgent`). Karena ratusan exe, proses bisa 1-3 menit.

> Daftar domain di file hosts adalah titik awal yang lazim dipakai. Kalau masih
> ada aktivasi yang lolos, tambahkan domainnya di `src/20-catalog.ps1`.

---

## 1. Penting: kenapa `https://blok.firewall.sap2000` tidak bisa dipakai

Tiga masalah, semuanya harus diperbaiki:

1. **Domainnya tidak valid.** `sap2000` bukan TLD, jadi `blok.firewall.sap2000`
   tidak akan pernah bisa di-resolve. Alamat harus domain milik Anda, misalnya
   `blok.absolutecomputer.com`.
2. **`irm ... | iex` hanya menjalankan kode PowerShell.** `irm` mengunduh teks,
   `iex` mengeksekusinya sebagai PowerShell. File `.bat` / `.cmd` tidak bisa
   dieksekusi dengan cara ini. Karena itu script di repo ini ditulis ulang dalam
   PowerShell (`.ps1`).
3. **Isi URL harus berupa teks script.** Server harus mengembalikan isi `.ps1`
   dengan `Content-Type: text/plain`, bukan halaman HTML.

File `.cmd` lama tetap ada di folder ini untuk pemakaian offline (klik dua kali),
tetapi bukan untuk metode `irm | iex`.

---

## 2. Cara pakai

### Cara langsung (tanpa domain sendiri) - sudah bisa dipakai sekarang

Itu tabel URL di atas. Contoh lengkap:

```powershell
# SAP2000
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/sap2000.ps1 | iex

# ETABS
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/etabs.ps1 | iex

# Hapus semua blokir (SAP2000 + ETABS)
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1 | iex
```

Script akan meminta akses Administrator sendiri (UAC), lalu membuka satu jendela
PowerShell baru untuk menjalankan prosesnya.

### Cara dengan domain sendiri (URL pendek & rapi)

Kalau ingin alamat seperti `https://blok.absolutecomputer.com/sap2000`:

1. Punya domain, terdaftar di Cloudflare (gratis).
2. Deploy `worker/worker.js` (lihat `worker/README.md`).
3. Build ulang dengan URL domain itu:

   ```powershell
   pwsh -File build.ps1 -BaseUrl https://blok.absolutecomputer.com
   ```

4. Commit `dist/` lalu push.

Hasilnya:

```
irm https://blok.absolutecomputer.com/sap2000 | iex
irm https://blok.absolutecomputer.com/etabs   | iex
irm https://blok.absolutecomputer.com/unblock | iex
```

---

## 3. Apa yang dilakukan script

**Windows Firewall** (`1. Windows Firewall`)

- Folder instalasi dideteksi otomatis per vendor (lihat `src/20-catalog.ps1`):
  - CSI: `C:\Program Files\Computers and Structures\SAP2000 *` / `ETABS *`
  - Corel: `C:\Program Files\Corel\Corel*`
  - Adobe: `C:\Program Files\Adobe\Adobe *`
  - Autodesk: `C:\Program Files\Autodesk\*`
  (semuanya juga dicek di `Program Files (x86)`).
- Mendaftarkan `*.exe` di folder itu sebagai rule **block** arah
  **Outbound + Inbound** untuk semua profil jaringan.
- Rule diberi grup `AbsoluteComputer Blocker - <produk>`, jadi mudah dihapus.
- Installer (`unins*`, `vc_redist`, `dotnetfx`, `setup`) dilewati.
- Kalau ada rule yang sudah ada, dilewati (tidak dobel).
- Beberapa produk memakai `ExtraFolders` (mis. `AdobeGCClient`,
  `Common Files\Autodesk Shared`).

**File hosts** (`2. File hosts`)

- Menambahkan `127.0.0.1 <domain>` dengan penanda
  `# Absolute Computer Blocker (<produk>)` untuk domain produk terkait,
  misalnya `license.csiamerica.com`, `activate.adobe.com`,
  `registeronce.autodesk.com`, `apps.corel.com`.
- File hosts lama dibackup dulu, lalu `ipconfig /flushdns`.

**Pencatatan**

- Log: `%ProgramData%\AbsoluteComputer\Blocker\logs\`
- Backup hosts: `%ProgramData%\AbsoluteComputer\Blocker\backups\`

Tidak ada file yang dihapus dan tidak ada registry yang diubah.

---

## 4. Membatalkan blokir

```powershell
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1 | iex
```

Yang dihapus: semua rule firewall dalam grup `AbsoluteComputer Blocker - *`
dan semua baris hosts yang ditandai (juga baris `127.0.0.1 <domain>` tanpa
penanda). Entri hosts lain tidak disentuh.

---

## 5. Opsi tambahan (kalau dijalankan sebagai file)

```powershell
.\dist\sap2000.ps1 -DryRun                       # lihat rencana, tidak mengubah apa pun
.\dist\sap2000.ps1 -AppFolder "D:\Apps\SAP2000 27"
.\dist\sap2000.ps1 -SkipHosts                    # hanya firewall
.\dist\sap2000.ps1 -SkipFirewall                 # hanya hosts
.\dist\etabs.ps1 -Unblock                        # buka blokir ETABS saja
```

---

## 6. Troubleshooting

| Gejala | Penyebab / solusi |
| --- | --- |
| `irm : Unable to connect` / error TLS | Windows PowerShell 5.1 lama. Jalankan dulu: `[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12` lalu ulangi `irm`. |
| Tidak ada UAC muncul | PowerShell dibuka dengan "Run as administrator"? Script butuh itu untuk menulis hosts. |
| `Folder instalasi tidak ditemukan` | Aplikasi belum terpasang, atau versinya beda. Tentukan manual: `.\dist\sap2000.ps1 -AppFolder "..."`. |
| `Cmdlet firewall tidak tersedia` | Windows 7. Butuh Windows 8 / Server 2012 atau lebih baru. |
| Masih bisa aktivasi | Cek `1. Windows Firewall` di output: rule harus `diblokir`, bukan `[FAIL]`. Aplikasi juga bisa memakai jalur lain (VPN/proxy) yang di luar cakupan script ini. |
| Ingin kembali normal | Jalankan `unblock.ps1`, atau pulihkan backup hosts dari `%ProgramData%\AbsoluteComputer\Blocker\backups\`. |

---

## 7. Menambah aplikasi lain

Tidak perlu menyentuh kode inti. Cukup 3 langkah:

**Langkah 1 - tambahkan entri di `src/20-catalog.ps1`:**

```powershell
sketchup = @{
    Id              = 'sketchup'
    Title           = 'SketchUp Pro'
    Source          = 'SketchUp licensing (trimble.com)'
    Roots           = (Get-AcVendorRoots -Vendor 'SketchUp')
    FolderPatterns  = @('SketchUp *')
    AllFolders      = $true
    ExtraFolders    = @()
    ExcludeKeywords = @()
    Domains         = @('licensing.sketchup.com', 'warehouse.sketchup.com')
    Directions      = @('Outbound', 'Inbound')
    Note            = 'Hanya folder SketchUp.'
}
```

**Langkah 2 - daftarkan target di `config.json`:**

```json
{ "file": "sketchup.ps1", "mode": "block", "products": ["sketchup"] }
```

Dan tambahkan `"sketchup"` ke daftar produk di target `unblock.ps1`.

**Langkah 3 - build dan push:**

```powershell
pwsh -File build.ps1
pwsh -File tools\test.ps1
git add -A
git commit -m "feat: tambah SketchUp"
git push
```

URL baru otomatis jadi:

```
irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/sketchup.ps1 | iex
```

### Kalau aplikasinya tidak ada di `Program Files`

Pakai `ExtraFolders` untuk folder absolut, atau jalankan dengan `-AppFolder`:

```powershell
.\dist\sketchup.ps1 -AppFolder "D:\Apps\SketchUp 2024"
.\dist\sketchup.ps1 -AppFolder "D:\Apps\A;D:\Apps\B"   # beberapa folder
```

### Tips menyusun katalog

- **Aplikasi dengan banyak versi terpasang bersamaan** (mis. `Adobe *`):
  `AllFolders = $true`.
- **Aplikasi yang cukup satu versi terbaru** (mis. CSI):
  `AllFolders = $false`.
- **Licensing client terpisah** (Adobe GC, Autodesk AdskLicensing):
  masukkan foldernya ke `ExtraFolders`.
- **Jangan blokir folder induk vendor** (mis. `C:\Program Files\Adobe`).
  Pakai `Roots` = folder induk + `FolderPatterns` = nama aplikasi, supaya
  deteksinya tepat.
- Kalau ada exe yang harus tetap jalan, tambahkan potongan namanya ke
  `ExcludeKeywords` (mis. `@('helper', 'update')`).

---

## 8. Struktur proyek

```
config.json              pengaturan repo, branch, versi, target build
build.ps1                gabungkan src\ + produk menjadi file tunggal di dist\
src\00-head.ps1          param, konstanta, banner
src\10-core.ps1          semua fungsi (firewall, hosts, elevasi, logging)
src\20-catalog.ps1       daftar produk, folder, domain
src\90-main.ps1          entry point
dist\                    HASIL BUILD - ini yang dipublikasikan & di-irm
tools\verify.ps1         cek ASCII + sintaks + hash sebelum publish
tools\test.ps1           unit test logika (tanpa mengubah sistem)
worker\                  Cloudflare Worker untuk domain sendiri
.github\workflows\       CI: build + test + verify di setiap push
```

`dist\*.ps1` adalah satu file utuh (tidak mengunduh file lain), karena `iex`
tidak bisa `dot-source` file remote dengan aman.

### Perintah development

```powershell
pwsh -File build.ps1        # build + verify
pwsh -File tools\test.ps1   # jalankan test
```

Semua file di `dist\` wajib **ASCII murni**. Ini supaya tidak rusak saat
dibaca Windows PowerShell 5.1 (yang decode teks `iex` secara berbeda dari
PowerShell 7). `build.ps1` dan `verify.ps1` akan menolak karakter non-ASCII.

---

## 9. Catatan

- Script mengubah konfigurasi sistem (firewall + hosts) dan butuh Administrator.
  Baca dan jalankan hanya dari sumber yang Anda percaya.
- Selalu review isi script sebelum dijalankan:
  `irm <url>` (tanpa `| iex`) untuk melihat isinya lebih dulu.
- Merek SAP2000 dan ETABS milik Computers & Structures, Inc. Proyek ini tidak
  berafiliasi dengan CSi.
