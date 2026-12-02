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
| Rilis | PR #17 `feat/week14-deployment-monitoring` → `develop` = merge `f5878e8`; PR #18 `develop` → `main` = merge `e032cc9`; run CI `main` [46989457479](https://github.com/Raditya-Z/244107020144-mobile-course/actions/runs/46989457479) **success** (8 m 43 d, 3 Des 2026 05:53–06:02 WIB: format, `analyze --fatal-infos`, `flutter test --coverage`, `build apk --release`, `build appbundle --release` semua lulus); tag anotasi `v1.2.0` (objek `bcff87d`) menunjuk `e032cc9` | `git log --oneline origin/main`, `git ls-remote --tags origin`, API `actions/runs` |
| GitHub Release | [v1.2.0 — Week 14: Deployment & Monitoring (beta candidate)](https://github.com/Raditya-Z/244107020144-mobile-course/releases/tag/v1.2.0), status **prerelease** (artefak debug-key signed dan distribusi satu perangkat uji), diterbitkan 3 Des 2026 06:18 WIB, tanpa lampiran biner (AAB 53 MB melewati batas unggah 25 MB per berkas; APK-nya bertanda debug key) | API `repos/…/releases/tags/v1.2.0` |

Build memakai debug key karena `BETA_KEYSTORE_PATH` dan tiga variabel signing
lainnya tidak diisi di mesin lokal maupun runner. Artefak tetap bisa diinstal di
perangkat uji; konsekuensinya dicatat pada bagian temuan.

Tag `v1.2.0` dibuat pukul 05:54 WIB, beberapa menit sebelum run CI `main`
selesai pada 06:02 WIB. Run-nya hijau, jadi tag tetap menunjuk commit yang
lolos pipeline, tetapi urutannya tidak ideal: seharusnya CI `main` hijau
terlebih dahulu, baru tag dinaikkan.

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
- Laporan event Analytics sudah terverifikasi di GA4 Realtime overview
  (`screenshots/12-analytics-realtime-events.png`), tetapi laporan standar GA4
  untuk rentang harian belum diperiksa karena custom event dapat tertahan ±24 jam.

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
  `beta_note_saved`. Setelah penyebab unggah dibereskan (lihat bagian 6 temuan #4),
  Play Services mengirim batch dengan respons `204`.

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

**Analytics juga terverifikasi di dashboard** (GA4 Realtime overview, property
`campus-notify-561a2`, 3 Desember 2026 ±05:20 WIB): kartu *Event count by Event
name* menampilkan `beta_telemetry_verified` **80** (64 %) dengan tabel
`beta_app_opened` 15, `screen_view` 15, `user_engagement` 10, `session_start` 2,
`app_exception` 1; Active users in last 30 minutes = 1. Nilai lengkap dan
catatan metodenya ada di `docs/firebase-dashboard-evidence.md` §5.1, fotonya
`screenshots/12-analytics-realtime-events.png`.

Sebelum 05:05 WIB bukti itu belum bisa diambil karena unggah Analytics dari
perangkat uji selalu ditolak. Rantai penyebab dan cara mengujinya dicatat apa
adanya di `docs/telemetry-logcat-evidence.md` §6–6.1:

- Event tetap dibuat SDK pada build release (`FA-SVC: Logging event …
  beta_telemetry_verified`), tetapi batch unggahnya `net::ERR_CONNECTION_REFUSED`.
- Kegagalan terjadi baik di Wi‑Fi `Dheracya` maupun saat jaringan aktif
  `MOBILE[LTE]`, dan aplikasi sistem lain (`com.heytap.pictorial`) gagal serupa,
  jadi bukan satu jaringan dan bukan paket ini saja.
- Host unggah terbuka dari Chrome di HP yang sama (halaman 404 Google).
- Penyebab akhirnya **Private DNS `dns.adguard.com` di jalur Play Services**.
  Dugaan ini sempat saya nyatakan gugur karena kueri DNS-over-TLS mandiri ke
  resolver itu mengembalikan `rcode=0`; uji tersebut tidak mewakili cara `Cronet`
  memakai resolver. Begitu pemilik perangkat mematikan Private DNS dari Setelan
  (tanpa perubahan kode, artefak, atau konfigurasi Firebase), batch antrean
  8.273 byte langsung terunggah `204` dan enam unggah berikutnya sukses.
- Koreksi ini sengaja tidak dihapus dari dokumen: temuan #4 di bagian 6
  menceritakan hipotesis yang salah dicabut, dan itu bagian dari bukti yang
  seharusnya dilaporkan.

Bukti visual sudah lengkap untuk keduanya: Crashlytics lewat
`screenshots/09-crashlytics-issues.png` (2 issue) dan
`screenshots/10-crashlytics-nonfatal-detail.png` (stack trace
`beta_diagnostics_page.dart:41`); Analytics lewat
`screenshots/12-analytics-realtime-events.png` (tabel Event count memuat
`beta_telemetry_verified`). `screenshots/11-analytics-events.png` tetap hanya
bukti percobaan dan tidak dipakai sebagai klaim.

## 6. Temuan dan dampak

| # | Temuan | Dampak | Bukti | Tindakan |
| --- | --- | --- | --- | --- |
| 1 | Crashlytics Gradle plugin 2.9.9 gagal pada Gradle 9.3.1: `Execution failed for task ':app:uploadCrashlyticsMappingFileRelease' > groovy/util/XmlSlurper` | Build AAB release gagal total, kandidat tidak bisa dibuat | `docs/ai-log-analysis.md` §verifikasi | Naikkan ke `com.google.firebase.crashlytics` 3.0.8 di `android/settings.gradle.kts`; build AAB lulus |
| 2 | `gen_snapshot` (android-x64-release) sempat diblokir kebijakan application control Windows pada percobaan build pertama | Build release gagal di tahap AOT | `docs/ai-log-analysis.md` §lingkungan | Diverifikasi bahwa binary berjalan normal lalu build diulang; lulus tanpa mengubah kebijakan sistem |
| 3 | Build memakai debug key karena keystore beta tidak dikonfigurasi | Artefak tidak cocok untuk Play Store; hanya sah untuk uji internal | `android/app/build.gradle.kts` (fallback `signingConfigs.findByName("beta") ?: debug`) | Sebelum upload Play: isi `BETA_KEYSTORE_*` dan jalankan `android-beta.yml` |
| 4 | Unggah Google Analytics dari Play Services perangkat uji selalu `net::ERR_CONNECTION_REFUSED` (Wi‑Fi maupun LTE, termasuk aplikasi sistem lain), sehingga nama event `beta_*` tidak muncul di GA4. Penyebabnya Private DNS `dns.adguard.com` pada jalur Play Services; dugaan ini sempat saya gugurkan lewat kueri DoT mandiri yang hasilnya `rcode=0` — uji itu tidak mewakili `Cronet`, jadi hipotesisnya salah dicabut | Bukti distribusi sempat tidak lengkap: crash terverifikasi, event Analytics belum. Setelah Private DNS dimatikan pemilik perangkat, batch tertunda 8.273 byte langsung terunggah `204` dan GA4 Realtime menampilkan `beta_telemetry_verified` 80 | `docs/telemetry-logcat-evidence.md` §6–6.1, `docs/firebase-dashboard-evidence.md` §5.1–5.2, `screenshots/12-analytics-realtime-events.png` | Selesai. Untuk rilis berikutnya: catat bahwa tester dengan Private DNS pemblokir iklan bisa tidak mengirim telemetry sama sekali, dan tambahkan pemeriksaan `204` pada `FA-SVC` ke daftar periksa verifikasi |
| 5 | Plugin Firebase memicu warning Kotlin Gradle Plugin lama saat `android.builtInKotlin=false` | Tidak memengaruhi hasil build; peringatan saja | `docs/ai-log-analysis.md` | Dibiarkan; ditindaklanjuti bila Flutter menaikkan baseline KGP |
| 6 | Parameter telemetry berpotensi membawa teks pengguna | Risiko bocornya data pribadi ke Analytics | `test/beta_telemetry_test.dart` | Semua event lewat `sanitizeEventParameters()`; test menolak email, nomor telepon, NIK, dan string panjang |

Tidak ada temuan crash pada alur utama (login, penyimpanan catatan, jawaban AI)
selama pengujian; satu-satunya crash fatal adalah crash uji yang memang
sengaja dipicu.

## 7. Keputusan

**Keputusan: lanjut, dengan distribusi tetap terbatas pada perangkat uji yang
diundang sendiri.** Build `1.2.0+3` lulus seluruh pemeriksaan mutu, terpasang dan
berfungsi pada perangkat uji, dan telemetry terbukti sampai ke dashboard: dua
laporan uji (crash fatal + error non-fatal) muncul di Crashlytics dengan
versi/build yang benar `1.2.0 (2003)` pada Oppo CPH2473 / Android 14, dan event
`beta_telemetry_verified` muncul di GA4 Realtime overview.

**Yang menahan perluasan distribusi** (menambah tester atau naik track): artefak
masih ditandatangani debug key sehingga tidak akan diterima Play Console, dan
pengalaman temuan #4 menunjukkan tester dengan Private DNS pemblokir iklan tidak
akan mengirim telemetry sama sekali tanpa terlihat. Keduanya syarat pada
refleksi README ("bukti apa yang diperlukan sebelum memperluas distribusi").

**Pemicu tahan otomatis** bila ditemukan pada build berikutnya: crash pada alur
login / penyimpanan catatan / AI, atau telemetry yang mengirim teks pengguna.
Tindakannya: hentikan undangan tester, perbaiki, naikkan build number, ulangi
bagian 2–5.

## 8. Langkah berikutnya

1. Verifikasi telemetry **selesai untuk Crashlytics dan Analytics**.
   - Crashlytics: 2 issue `1.2.0 (2003)` dari Oppo CPH2473 / Android 14
     (`screenshots/09-crashlytics-issues.png`,
     `screenshots/10-crashlytics-nonfatal-detail.png`).
   - Analytics: GA4 Realtime overview menampilkan `beta_telemetry_verified` 80
     dan `beta_app_opened` 15 (`screenshots/12-analytics-realtime-events.png`,
     nilai lengkap di `docs/firebase-dashboard-evidence.md` §5.1).
     `screenshots/11-analytics-events.png` dipertahankan sebagai bukti percobaan
     yang gagal, bukan sebagai bukti hasil.
   - Yang masih perlu ditindaklanjuti dari sini: memeriksa laporan standar GA4
     "Events" setelah ±24 jam untuk memastikan nama event yang sama juga muncul
     di laporan non-Realtime, dan menambahkan langkah "cek respons `204` pada
     `FA-SVC`" ke daftar periksa rilis karena kegagalan unggah tidak tampak di
     aplikasi.
2. **Selesai pada 3 Desember 2026.** PR #17 `feat/week14-deployment-monitoring`
   → `develop` (`f5878e8`) dan PR #18 `develop` → `main` (`e032cc9`) sudah
   di-merge, run CI `main` 46989457479 berkesimpulan `success`, tag anotasi
   `v1.2.0` menunjuk commit rilis `e032cc9`, dan GitHub Release `v1.2.0`
   diterbitkan sebagai prerelease. Nilai lengkapnya ada di bagian 1.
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
