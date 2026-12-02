# Laporan Rilis Beta — campus_notify 1.2.0 (build 3)

Disusun untuk Tugas Minggu 14 (Deployment dan Monitoring). Semua angka, tanggal,
dan kutipan di file ini berasal dari perintah yang benar-benar dijalankan pada
3 Desember 2026. Tidak ada angka dashboard yang dikarang; bagian yang belum
terverifikasi ditandai jelas.

## 1. Kandidat rilis

| Item | Nilai | Cara memperoleh |
| --- | --- | --- |
| Versi | `1.2.0` | `pubspec.yaml` baris `version: 1.2.0+3` |
| Build number | `3` | dinaikkan dari `1.1.0+2` (rilis Minggu 13, tag `v1.1.0`) |
| `applicationId` | `com.example.campus_notify` | `android/app/build.gradle.kts` |
| AAB | `build/app/outputs/bundle/release/app-release.aab` — 55.543.524 byte (53.0 MB), dibuat 2026-12-03 01:11 | `flutter build appbundle --release` |
| SHA-256 AAB | `f17a04e37d599201cf59262fe5f72dff59e17233b9f459e6af44b159e42f0406` | `sha256sum` |
| APK arm64 | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` — 20.052.222 byte (19.1 MB) | `flutter build apk --release --split-per-abi --target-platform android-arm64` |
| SHA-256 APK | `4738b4be71abf418ce569c9910fae84bd66798cb53cddc9848ffc0584ccec22c` | `sha256sum` |
| Build tools | Flutter 3.47.6 / Dart 3.13.5, AGP 9.1.1, Gradle 9.3.1, Crashlytics plugin 3.0.8 | `flutter --version`, `android/*.gradle.kts` |
| Commit kandidat | `31343b3` — `feat(week14): add beta candidate with Crashlytics and Analytics telemetry` pada branch `feat/week14-deployment-monitoring` (dibuat dari `origin/develop` = `cd78a1c`); `1d09570` = SHA artefak final hasil build parity | `git log` |
| Pipeline | `.github/workflows/flutter-ci.yml` (diarahkan ke `14-week-14-deployment-monitoring`) dan `.github/workflows/android-beta.yml` (`workflow_dispatch`) | file workflow di root repository |

Build memakai debug key karena `BETA_KEYSTORE_PATH` dan tiga variabel signing
lainnya tidak diisi di mesin lokal maupun runner. Artefak tetap bisa diinstal di
perangkat uji; konsekuensinya dicatat pada bagian temuan.

### Catatan rilis 1.2.0+3

Perubahan:

- Crashlytics + Analytics dipasang pada build release; handler error dipasang
  setelah `Firebase.initializeApp()` dan hanya aktif di luar mode debug.
- Katalog event beta (`beta_app_opened`, `beta_note_saved`,
  `beta_ai_answer_received`, `beta_telemetry_verified`) dengan sanitizer
  parameter; judul catatan dan isi percakapan AI tidak dikirim.
- Halaman **Diagnostik Beta** (`/diagnostik-beta`) menampilkan versi/build/mode
  build/status telemetry dan menyediakan aksi verifikasi.
- Signing release opsional dari environment; plugin Firebase diterapkan
  bersyarat supaya CI tanpa `google-services.json` tetap lulus.
- `com.google.firebase.crashlytics` dinaikkan ke 3.0.8 (2.9.9 tidak cocok dengan
  Gradle 9.3.1).

Batasan:

- Build kandidat ditandatangani debug key; belum layak untuk track Play Store.
- Distribusi baru sampai satu perangkat uji; Play Console dan Firebase App
  Distribution belum dipakai.
- Laporan event Analytics pada dashboard belum diambil tangkapan layarnya
  (bagian 5 dan 8).

## 2. Pemeriksaan mutu pada kandidat

Perintah dijalankan di folder ini, urutan sama dengan pipeline:

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter pub get` | lulus |
| `dart format --output=none --set-exit-if-changed .` | lulus |
| `flutter analyze --fatal-infos` | 0 issue |
| `flutter test --coverage` | 67 test lulus, cakupan baris 79,5 % (662/833 baris lcov) |
| `flutter build appbundle --release` | lulus, AAB 53.0 MB |
| `flutter build apk --release --split-per-abi --target-platform android-arm64` | lulus, versionCode 2003 |
| `flutter build apk --release` tanpa `google-services.json` | lulus (plugin Firebase diterapkan bersyarat) |
| `flutter build appbundle --release` tanpa `google-services.json` (parity CI) | lulus — `Running Gradle task 'bundleRelease'... 60.9s`, AAB 53.0 MB |

Build AAB tidak byte-reproducible. Setelah pemeriksaan parity, AAB dibangun ulang
dengan `google-services.json` supaya artefak di disk kembali menjadi kandidat
Firebase (01:11, SHA-256 pada bagian 1). APK `--split-per-abi` yang diinstal di
perangkat tidak dibangun ulang, jadi checksum-nya tetap dari build 00:29.

## 3. Bukti distribusi

Yang **benar-benar dilakukan**:

1. AAB dan APK release dibangun dari source di atas, lalu checksum-nya dicatat
   (tabel bagian 1).
2. APK arm64 dipasang ke perangkat uji dengan `adb install -r
   build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.
3. `adb shell dumpsys package com.example.campus_notify` mengonfirmasi hasil
   pemasangan:

   ```text
   versionCode=2003 minSdk=24 targetSdk=36
   versionName=1.2.0
   firstInstallTime=2026-12-03 00:30:18
   lastUpdateTime=2026-12-03 00:30:18
   ```

4. `am start` dipakai untuk membuka aplikasi, dan seluruh alur utama diuji manual
   pada build release (bukan debug), dengan tangkapan layar dari perangkat yang
   sama (`screenshots/01`–`08`).

Ini adalah distribusi privat ke satu tester (perangkat uji pemilik repository),
bukan distribusi melalui track Google Play maupun Firebase App Distribution.

Yang **tidak dilakukan**, dan alasannya:

| Jalur | Status | Alasan |
| --- | --- | --- |
| Google Play Console — internal testing track | tidak dijalankan | akun praktikum tidak punya proyek Play Console; langkah yang akan dijalankan ada di bagian 8 |
| Firebase App Distribution (`firebase appdistribution:distribute`) | tidak dijalankan dari mesin lokal | butuh CI token proyek; langkahnya sudah disiapkan sebagai step bersyarat di `.github/workflows/android-beta.yml` dan baru aktif bila secret diisi |
| Undangan grup penguji beta | tidak dikirim | hanya satu tester perangkat; tidak ada daftar tester yang perlu diundang |

## 4. Hasil uji perangkat

Perangkat: OPPO CPH2473, Android 14 (SDK 34), seri `9d35dde2`.

| # | Langkah | Harapan | Aktual | Bukti |
| --- | --- | --- | --- | --- |
| 1 | Buka aplikasi (build release) | Aplikasi tampil, build teridentifikasi | Layar login tampil; halaman Diagnostik Beta menunjukkan Versi `1.2.0`, Build `2003`, Mode build `release`, Telemetry `aktif` | `screenshots/01-login-build.png`, `screenshots/04-diagnostics-build-info.png` |
| 2 | Login dengan email + password uji | Sesi tersimpan aman, masuk beranda | Beranda terbuka, muncul item **Diagnostik Beta** | `screenshots/02-login-filled.png`, `screenshots/03-home-beta-entry.png` |
| 3 | Tekan **Kirim event Analytics uji** | Event tercatat tanpa data pribadi | Pesan konfirmasi muncul; logcat menunjukkan `beta_telemetry_verified` (`screen_name=diagnostics`) | `screenshots/05-analytics-event-sent.png`, `docs/telemetry-logcat-evidence.md` §5 |
| 4 | Tekan **Catat error non-fatal uji** | Laporan dikirim ke Crashlytics | Error tercatat pada 00:43:35 dan muncul di dashboard sebagai issue non-fatal `1.2.0 (2003)` dengan keys `beta_verification=true` | `screenshots/06-nonfatal-error-recorded.png`, `docs/firebase-dashboard-evidence.md` §3, `docs/telemetry-logcat-evidence.md` §3 |
| 5 | Simpan catatan "Uji rilis beta" | Catatan tersimpan, hanya metadata yang dikirim | Catatan muncul di daftar; event `beta_note_saved` dengan `screen_name=notes`, judul tidak dikirim | `screenshots/07-note-saved.png` |
| 6 | Tanya ke asisten AI | Jawaban muncul; event hanya membawa sumber & panjang | Jawaban diterima; test widget membuktikan parameter hanya `source`/`length` | `test/chat_screen_test.dart` |
| 7 | Tekan **Crash fatal (perangkat uji saja)** | Aplikasi berhenti, laporan muncul di dashboard | Crash `FirebaseCrashlyticsTestCrash` pada 00:48:59; dashboard menampilkan issue "1 crash event affecting 1 user", versi `1.2.0 (2003)` | `screenshots/08-after-fatal-crash.png`, `docs/firebase-dashboard-evidence.md` §2, `docs/telemetry-logcat-evidence.md` §4 |
| 8 | Pasang build tanpa `google-services.json` (CI parity) | Build tetap lulus | `flutter build apk --release` lulus setelah file konfigurasi dipindahkan sementara | catatan README bagian "Pemeriksaan dan signing" |

Alur lama hasil Minggu 10–13 (login, CRUD catatan, cache AI, kuota, halaman
diagnostik) tetap berjalan; tidak ada regresi yang terlihat pada pengujian
manual ini.

## 5. Sinyal monitoring

Dari perangkat (bukti nyata, lihat `docs/telemetry-logcat-evidence.md`):

- Crashlytics SDK 20.1.1 dan App Measurement Analytics aktif pada build release.
- Settings server: `"status":"activated"`, `collect_reports=true`,
  `sessions_enabled=true`.
- Dua unggahan laporan ke `crashlyticsreports-pa.googleapis.com/v1/firelog/legacy/batchlog`
  mengembalikan HTTP 200 (satu non-fatal, satu fatal).
- Tiga event Analytics dihasilkan SDK: `beta_app_opened`, `beta_telemetry_verified`,
  `beta_note_saved`. Catatan: berbeda dengan Crashlytics, unggah batch Analytics
  dari Play Services ditolak koneksi (`net::ERR_CONNECTION_REFUSED`), jadi event
  ini terbukti dikirim aplikasi tetapi belum terbukti sampai ke laporan dashboard.

Dari dashboard (dibuka 3 Desember 2026 ±01:00 WIB, nilai lengkap di
[`firebase-dashboard-evidence.md`](firebase-dashboard-evidence.md)):

- Crashlytics, filter Last 7 days (Nov 27 – Dec 3), state Open: **2 issue** —
  1 crash fatal dan 1 non-fatal.
- Fatal: `FirebaseCrashlyticsTestCrash - This is a test crash caused by calling
  .crash() in Dart.` — "1 crash event affecting 1 user", versi
  **1.2.0 (2003)**, Oppo CPH2473, Android 14, waktu 00:48:59 (sama dengan logcat).
- Non-fatal: `_BetaDiagnosticsPageState._recordNonFatalError — Bad state:
  Verifikasi Crashlytics build beta` di
  `beta_diagnostics_page.dart:41` — "1 non-fatal event affecting 1 user", versi
  **1.2.0 (2003)**, waktu 00:43:35. Keys: `beta_verification=true`.
- Crash-free users 0 %, crash-free sessions 75 %, ANRs belum ada data.
- Stack trace, keys, dan event summary tidak memuat email, NIM, nomor telepon,
  token, atau payload login.

Masih belum terverifikasi: nama event `beta_*` terlihat di **laporan Analytics
dashboard**. Penyebabnya sudah ditemukan dan berada di luar kode aplikasi —
lihat `docs/telemetry-logcat-evidence.md` §6 dan
`docs/firebase-dashboard-evidence.md` §5. Ringkasannya:

- GA4 `Admin → Data streams` memiliki stream Android `com.example.campus_notify`
  (ID `16047982514`) dengan status "No data received in past 48 hours."
- Event tetap dibuat SDK pada build release (`FA-SVC: Logging event …
  beta_telemetry_verified`), tetapi batch unggahnya selalu
  `net::ERR_CONNECTION_REFUSED`, termasuk setelah `com.google.android.gms`
  di-restart dan prop debug Analytics dikosongkan.
- Host unggah yang sama terbuka dari Chrome di HP yang sama (halaman 404 Google)
  dan Private DNS `dns.adguard.com` terbukti tidak memblokir domain itu (kueri
  DoT langsung `rcode=0`), jadi bukan DNS dan bukan satu jaringan tertentu —
  kegagalan terjadi di Wi‑Fi maupun `MOBILE[LTE]`. Aplikasi sistem lain
  (`com.heytap.pictorial`) gagal dengan cara yang sama, jadi ini kondisi unggah
  Play Services pada perangkat uji.
- GA4 "Realtime overview" dibuka ±2 menit setelah event dikirim dan tetap
  "No data available".

Status rinci per percobaan ada di `docs/firebase-dashboard-evidence.md` §5.

Bukti Crashlytics sudah lengkap secara visual: `screenshots/09-crashlytics-issues.png`
(2 issue) dan `screenshots/10-crashlytics-nonfatal-detail.png` (stack trace
`beta_diagnostics_page.dart:41`).

## 6. Temuan dan dampak

| # | Temuan | Dampak | Bukti | Tindakan |
| --- | --- | --- | --- | --- |
| 1 | Crashlytics Gradle plugin 2.9.9 gagal pada Gradle 9.3.1: `Execution failed for task ':app:uploadCrashlyticsMappingFileRelease' > groovy/util/XmlSlurper` | Build AAB release gagal total, kandidat tidak bisa dibuat | `docs/ai-log-analysis.md` §verifikasi | Naikkan ke `com.google.firebase.crashlytics` 3.0.8 di `android/settings.gradle.kts`; build AAB lulus |
| 2 | `gen_snapshot` (android-x64-release) sempat diblokir kebijakan application control Windows pada percobaan build pertama | Build release gagal di tahap AOT | `docs/ai-log-analysis.md` §lingkungan | Diverifikasi bahwa binary berjalan normal lalu build diulang; lulus tanpa mengubah kebijakan sistem |
| 3 | Build memakai debug key karena keystore beta tidak dikonfigurasi | Artefak tidak cocok untuk Play Store; hanya sah untuk uji internal | `android/app/build.gradle.kts` (fallback `signingConfigs.findByName("beta") ?: debug`) | Sebelum upload Play: isi `BETA_KEYSTORE_*` dan jalankan `android-beta.yml` |
| 4 | Unggah Google Analytics dari Play Services pada perangkat uji selalu `net::ERR_CONNECTION_REFUSED` di Wi‑Fi maupun LTE sehingga nama event `beta_*` tidak muncul di laporan GA4 (stream Android `16047982514` = "No data received in past 48 hours"), padahal host yang sama terbuka dari Chrome di HP yang sama dan DNS-nya tidak diblokir | Bukti distribusi belum 100 % lengkap: crash terverifikasi di dashboard, event Analytics belum | `docs/telemetry-logcat-evidence.md` §6, `docs/firebase-dashboard-evidence.md` §5 | Perlu perangkat yang unggah Analytics-nya berhasil (uji lain, atau Private DNS dimatikan manual dari Setelan karena adb menolaknya), lalu potret GA4 Realtime ke `screenshots/12-analytics-realtime-events.png`. Tidak dibuat screenshot pengganti/edited |
| 5 | Plugin Firebase memicu warning Kotlin Gradle Plugin lama saat `android.builtInKotlin=false` | Tidak memengaruhi hasil build; peringatan saja | `docs/ai-log-analysis.md` | Dibiarkan; ditindaklanjuti bila Flutter menaikkan baseline KGP |
| 6 | Parameter telemetry berpotensi membawa teks pengguna | Risiko bocornya data pribadi ke Analytics | `test/beta_telemetry_test.dart` | Semua event lewat `sanitizeEventParameters()`; test menolak email, nomor telepon, NIK, dan string panjang |

Tidak ada temuan crash pada alur utama (login, penyimpanan catatan, jawaban AI)
selama pengujian; satu-satunya crash fatal adalah crash uji yang memang
sengaja dipicu.

## 7. Keputusan

**Keputusan: lanjut, dengan distribusi tetap terbatas pada perangkat uji yang
diundang sendiri.** Build `1.2.0+3` lulus seluruh pemeriksaan mutu, terpasang dan
berfungsi pada perangkat uji, dan dua laporan uji (crash fatal + error non-fatal)
terbukti muncul di dashboard Crashlytics dengan versi/build yang benar
`1.2.0 (2003)` pada perangkat Oppo CPH2473 / Android 14.

**Yang menahan perluasan distribusi** (menambah tester atau naik track):
belum ada bukti nama event di laporan Analytics, dan artefak masih ditandatangani
debug key sehingga tidak akan diterima Play Console. Keduanya syarat pada
refleksi README ("bukti apa yang diperlukan sebelum memperluas distribusi").

**Pemicu tahan otomatis** bila ditemukan pada build berikutnya: crash pada alur
login / penyimpanan catatan / AI, atau telemetry yang mengirim teks pengguna.
Tindakannya: hentikan undangan tester, perbaiki, naikkan build number, ulangi
bagian 2–5.

## 8. Langkah berikutnya

1. Dashboard Crashlytics **terverifikasi dan sudah difoto**: 2 issue
   `1.2.0 (2003)` dari Oppo CPH2473 / Android 14
   (`screenshots/09-crashlytics-issues.png`,
   `screenshots/10-crashlytics-nonfatal-detail.png`, nilai lengkap di
   `docs/firebase-dashboard-evidence.md`). Tersisa bukti event Analytics:
   `screenshots/11-analytics-events.png` baru menunjukkan judul laporan GA4
   dengan grafik kosong (tabel nama event tidak dirender), jadi belum dihitung
   sebagai bukti. Hambatannya sudah dipastikan bukan kode: unggah Analytics dari
   Play Services pada perangkat uji mengembalikan `net::ERR_CONNECTION_REFUSED`
   baik di Wi‑Fi maupun LTE (`docs/telemetry-logcat-evidence.md` §6).
   Langkah berikutnya: pakai perangkat yang unggah Analytics-nya berhasil —
   perangkat uji lain, atau perangkat yang sama setelah Private DNS dimatikan
   dari Setelan (adb menolakannya) — picu **Kirim event Analytics uji** dari
   halaman Diagnostik Beta, pastikan logcat `FA-SVC` tidak lagi menampilkan
   `Network upload failed`, lalu
   potret tabel *Event count by Event name* pada GA4 Realtime overview sebagai
   `screenshots/12-analytics-realtime-events.png`. Prop
   `debug.firebase.analytics.app` sengaja dibiarkan kosong agar yang dibuktikan
   adalah data build rilis, bukan DebugView.
2. Buka PR `feat/week14-deployment-monitoring` → `develop`, catat tautan run CI
   yang hijau di bagian 1, lalu (setelah merge) naikkan tag rilis berikutnya.
3. Jalankan `android-beta.yml` lewat `workflow_dispatch` setelah secret
   `FIREBASE_CI_TOKEN`, `FIREBASE_APP_ID`, `BETA_TESTER_GROUP`, dan
   `BETA_KEYSTORE_*` diisi; simpan tautan artefak `beta-aab` sebagai bukti
   distribusi CI.
4. Bila akses Play Console tersedia: upload AAB ke internal testing, isi catatan
   rilis, tambahkan tester, lalu pasang dari Play Store dan ulangi bagian 4.
5. Tambah pemeriksaan `flutter build ipa` hanya bila proyek nanti punya signing
   iOS (saat ini di luar cakupan modul).

## 9. Catatan privasi

Log yang dipakai untuk analisis disamarkan sebelum dikirim ke AI: `session UUID`
Crashlytics, UID Android, dan `org_id` diganti `[disamarkan]`; tidak ada isi
catatan, teks percakapan AI, API key, kredensial, atau nomor telepon yang masuk
ke layanan AI maupun monitoring. Nama tester tidak ditulis di laporan ini —
tester adalah pemilik perangkat dan repository.
