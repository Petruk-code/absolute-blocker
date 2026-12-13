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
| **Buka blokir** | `irm https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1 \| iex` |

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

- Mencari folder instalasi terbaru secara otomatis:
  `C:\Program Files\Computers and Structures\SAP2000 *` atau `ETABS *`
  (termasuk `Program Files (x86)`).
- Mendaftarkan *semua* `*.exe` di folder itu sebagai rule **block** arah
  **Outbound + Inbound** untuk semua profil jaringan.
- Rule diberi grup `AbsoluteComputer Blocker - <produk>`, jadi mudah dihapus.
- Installer (`unins*`, `vc_redist`, `dotnetfx`) dilewati.
- Kalau ada rule yang sudah ada, dilewati (tidak dobel).

**File hosts** (`2. File hosts`)

- Menambahkan `127.0.0.1 <domain>` dengan penanda
  `# Absolute Computer Blocker (<produk>)` untuk:
  - `license.csiamerica.com`
  - `licensing.computersandstructures.com`
  - `activation.csiamerica.com`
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

## 7. Struktur proyek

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

## 8. Catatan

- Script mengubah konfigurasi sistem (firewall + hosts) dan butuh Administrator.
  Baca dan jalankan hanya dari sumber yang Anda percaya.
- Selalu review isi script sebelum dijalankan:
  `irm <url>` (tanpa `| iex`) untuk melihat isinya lebih dulu.
- Merek SAP2000 dan ETABS milik Computers & Structures, Inc. Proyek ini tidak
  berafiliasi dengan CSi.
