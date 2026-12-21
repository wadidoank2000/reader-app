# Status proyek reader_app

Catatan untuk melanjutkan pekerjaan. Terakhir diperbarui di akhir sesi pertama.

## Tujuan
Aplikasi pembaca ebook (EPUB dan PDF) untuk Android dan iOS, model freemium (gratis dasar, Pro berbayar).
KOReader (AGPL-3.0) hanya dipakai sebagai referensi fitur. Tidak ada kodenya di sini.

## Stack
- Flutter (SDK di `C:\Users\spice\dev\flutter`, versi 3.50.3 stable)
- EPUB: epub.js 0.3.93 (BSD-2) + JSZip 3.10.1 (dipakai di bawah MIT), dalam WebView `flutter_inappwebview` **6.2.0-beta.3**
  (versi stabil 6.1.5 gagal build di Gradle terbaru karena `proguard-android.txt`)
- PDF: `pdfrx`
- Penyimpanan lokal: `shared_preferences` (daftar buku, penanda, pengaturan baca)

## Sudah ada
- Perpustakaan: impor PDF/EPUB, hapus dengan geser, batas 20 buku untuk free, paywall
- Pembaca PDF: halaman terakhir tersimpan, penanda, daftar isi (outline), pencarian teks dengan sorotan, indikator halaman (belum teruji di ponsel)
- Pembaca EPUB: ketuk/geser, tema terang/sepia/gelap, ukuran huruf, jarak baris, jenis huruf (bawaan buku/serif/sans/mono), perataan, margin, daftar isi,
  progres tersimpan, penanda, pencarian teks
- `EntitlementService` (stub). Tombol berlangganan belum terhubung ke pembayaran.
  Tombol "[Debug] Aktifkan Pro" hanya muncul di mode debug.

- Halaman Pengaturan (status Pro, jumlah buku, versi) dan daftar lisensi open source (termasuk epub.js dan JSZip). Belum teruji di ponsel.

## Belum ada
- Highlight dan catatan (rencana fitur Pro pertama)
- Pembayaran (RevenueCat / Play Billing / StoreKit)
- Sinkronisasi cloud, OPDS, statistik
- Build dan uji iOS

## Identitas aplikasi
- Nama: **LavReader**
- Package ID (Android) dan Bundle ID (iOS) untuk uji: `io.github.wadidoank2000.lavreader`
  Sebelum upload pertama ke Play Store, putuskan ID final, karena ID tidak bisa diganti setelah aplikasi dipublikasikan.
- Ikon: buku terbuka putih di atas biru `#3D5A80`, dibuat otomatis (`assets/icon/`), dipasang lewat `flutter_launcher_icons`.
  Ubah gambar lalu jalankan `dart run flutter_launcher_icons` untuk membuat ulang.
- Nama paket Dart tetap `reader_app` (hanya nama internal, tidak terlihat pengguna).

## Repo dan CI
- GitHub: https://github.com/wadidoank2000/reader-app (saat ini **publik**, bisa dikembalikan ke Private)
- Identitas commit: `wadidoank2000 <63055942+wadidoank2000@users.noreply.github.com>`
- GitHub Actions (`.github/workflows/ci.yml`): **tidak jalan**, akun GitHub terkunci karena masalah billing
- Codemagic (`codemagic.yaml`, workflow `Android debug APK`): dipakai sebagai gantinya.
  Mesin `mac_mini_m2`, jatah gratis 250 menit macOS per bulan, build dimulai manual,
  langkah Test memakai `ignore_failure: true`.
  Saat ini build sedang antre ("All machines are busy"), menunggu mesin kosong.

## Temuan uji di ponsel dan perbaikannya
| Temuan | Status |
|---|---|
| Ketuk tengah hanya berfungsi di awal bab | Diperbaiki di `fd5a3d7`, **sudah terkonfirmasi di ponsel** |
| Teks bab berubah merah saat disentuh | Perbaikan di `97923fe` (sudah di GitHub), **belum teruji**; build Codemagic untuk commit ini sedang antre. Penyebabnya dugaan (warna `:active` bawaan WebView) |

Daftar uji lengkap 26 nomor sudah dikirim di chat. Baru sebagian yang dijalankan (nomor 9 dan sebagian 7).

## Langkah berikutnya
1. `git push` (commit catatan dan perubahan nama/ikon belum di GitHub).
2. Di Codemagic: Start new build, **branch `main`**, workflow `Android debug APK`.
3. Uninstall aplikasi lama di ponsel, pasang `app-debug.apk` baru (kunci debug berbeda tiap build).
4. Cek apakah teks merah sudah hilang. Jika masih, kirim judul/sumber EPUB dan screenshot.
5. Lanjutkan daftar uji lainnya, kirim semua temuan sekaligus.
6. Uji penanda dan pencarian PDF di ponsel. Berikutnya: halaman pengaturan + lisensi, lalu highlight dan catatan.

## Hal yang perlu diingat
- Token GitHub fine-grained (izin Contents dan Workflows, hanya repo ini) tersimpan di Windows Credential Manager. Jangan menempelkannya ke chat atau file.
- Ruang disk di drive C: terbatas (sekitar 19,7 GB kosong saat dicek).
- `flutter test` tidak bisa jalan lokal (butuh Visual Studio dengan komponen C++). Tes hanya jalan di CI.
- Jangan masukkan kode GPL/AGPL ke aplikasi ini. Semua dependensi harus berlisensi permisif.

## Target pengguna dan urutan fitur (disepakati di sesi 1)
Target: pelajar (PDF/jurnal), pembaca novel, pembelajar bahasa, pembaca manga.
1. Dasar rilis: stabilitas, pengaturan tampilan (font, margin), halaman Pengaturan + lisensi, sampul dan perpustakaan, buka file dari luar (Open with / Share), persiapan toko.
2. Lapisan seleksi teks: highlight, catatan, kamus/terjemahan dari teks terpilih (melayani 3 dari 4 segmen).
3. Pembaca CBZ untuk manga (kanan-ke-kiri, dua halaman, zoom, preload).
4. Khusus pelajar: mode gelap PDF, ekspor catatan, daftar kosakata.
5. TTS, pembayaran sungguhan, sinkronisasi cloud.
DjVu (hasil riset detail): library GPL (DjVuLibre, DjVu.js library, djvu-html5, crate Rust `djvu`) TIDAK boleh dipakai.
Satu-satunya kandidat permisif yang ditemukan: `djvu-rs` (MIT, github.com/matyushkin/djvu-rs, pengembang tunggal, dibuat Apr 2026, masih 1.0.0-rc).
Syarat sebelum dipakai: tinjau hukum (asal-usul kode "dari spesifikasi", paten ZP-coder/IW44), lalu proof-of-concept WASM di WebView.
Sampai itu selesai, DjVu tidak masuk rilis. CBZ lebih dulu.