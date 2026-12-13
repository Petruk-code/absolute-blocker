# Custom domain (`irm https://blok.domain.com/sap2000 | iex`)

Repo ini bisa disajikan lewat domain sendiri supaya URL-nya pendek dan rapi.
Hasil akhirnya:

```
irm https://blok.absolutecomputer.com/sap2000 | iex
irm https://blok.absolutecomputer.com/etabs   | iex
irm https://blok.absolutecomputer.com/unblock | iex
```

## Syarat

- Domain sudah terdaftar di Cloudflare (paket gratis cukup).
- `dist/` sudah di-push ke branch `main` (worker mengambil dari
  `raw.githubusercontent.com`).

## Langkah (Cloudflare Worker)

1. Install Wrangler:

   ```powershell
   npm install -g wrangler
   wrangler login
   ```

2. Edit `worker/wrangler.toml`:
   - aktifkan baris `routes`
   - ganti `blok.absolutecomputer.com` / `absolutecomputer.com`

3. Deploy:

   ```powershell
   cd worker
   wrangler deploy
   ```

4. Pastikan DNS record untuk `blok` sudah ada (Worker route otomatis membuat
   record kalau zone-nya sama; kalau belum, tambahkan CNAME `blok` ->
   `absolutecomputer.com` dengan proxy ON).

5. Build ulang script supaya URL internal (dipakai saat elevasi UAC) menunjuk
   ke domain baru, lalu commit & push:

   ```powershell
   pwsh -File build.ps1 -BaseUrl https://blok.absolutecomputer.com
   git add dist
   git commit -m "build: gunakan domain blok.absolutecomputer.com"
   git push
   ```

## Alternatif tanpa Worker (redirect biasa)

Kalau hanya butuh redirect (bukan menyajikan isi), `irm` tetap bisa mengikuti
redirect 301/302. Contoh untuk Cloudflare Pages / Netlify (`_redirects`):

```
/sap2000  https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/sap2000.ps1  302
/etabs    https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/etabs.ps1    302
/unblock  https://raw.githubusercontent.com/Petruk-code/absolute-blocker/main/dist/unblock.ps1  302
```

Catatan: dengan cara redirect, URL di dalam script (untuk elevasi UAC) tetap
memakai `raw.githubusercontent.com`, dan itu tidak masalah.
