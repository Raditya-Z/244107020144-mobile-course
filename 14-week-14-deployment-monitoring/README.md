# Week 14 — Deployment dan Monitoring

Folder ini berisi aplikasi `campus_notify` (kelanjutan Minggu 13) yang disiapkan
sebagai kandidat rilis beta: nomor build dinaikkan, AAB release dibuat,
Crashlytics dan Analytics dikonfigurasi, dan sinyal rilis dicatat di
[`docs/release-report.md`](docs/release-report.md) sesuai modul
[14 - Deployment dan Monitoring](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html).

## Kandidat rilis

| Item | Nilai |
| --- | --- |
| Versi aplikasi | `1.2.0` (`pubspec.yaml`: `version: 1.2.0+3`) |
| Build number | `3` (dinaikkan dari `1.1.0+2` pada rilis Minggu 13) |
| AAB | `build/app/outputs/bundle/release/app-release.aab` — 53.0 MB (55.543.524 byte), build 2026-12-03 01:11 |
| APK uji | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` — 19.1 MB (20.052.222 byte) |
| SHA-256 AAB | `f17a04e37d599201cf59262fe5f72dff59e17233b9f459e6af44b159e42f0406` |
| SHA-256 APK | `4738b4be71abf418ce569c9910fae84bd66798cb53cddc9848ffc0584ccec22c` |
| Perangkat uji | OPPO CPH2473, Android 14 (SDK 34) |

Commit kandidat dan tautan CI dicatat pada `docs/release-report.md`.

## Dari CI ke rilis beta

| Langkah modul | Yang dilakukan di proyek ini |
| --- | --- |
| Commit kandidat lulus analisis dan test | `dart format --set-exit-if-changed`, `flutter analyze --fatal-infos`, `flutter test --coverage` dijalankan pada commit yang sama; pipeline `flutter-ci.yml` diarahkan ke folder ini |
| Naikkan nomor build, buat AAB | `version: 1.2.0+3`, `flutter build appbundle --release` |
| Unggah ke track pengujian internal | Google Play Console tidak tersedia pada akun praktikum; distribusi dilakukan lewat jalur alternatif (lihat bagian Distribusi) |
| Kumpulkan laporan, crash, sinyal penggunaan | Crashlytics + Analytics, halaman **Diagnostik Beta**, `docs/release-report.md` |
| Reproduksi, perbaiki, putuskan lanjut/tahan | Temuan dan keputusan tercatat di `docs/release-report.md` |

Workflow tambahan [`.github/workflows/android-beta.yml`](../.github/workflows/android-beta.yml)
(`workflow_dispatch`) membangun AAB dari satu commit yang tercatat, menyimpannya
sebagai artefak `beta-aab`, dan hanya menjalankan unggah Firebase App Distribution
bila secret distribusi diisi. Workflow ini tidak otomatis berjalan pada setiap
push supaya artefak pipeline Minggu 13 tidak tercampur.

## Pemeriksaan dan signing

Perintah yang dijalankan pada folder ini (sama dengan isi pipeline):

```text
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release
```

Hasil pemeriksaan lokal:

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | lulus (setelah `dart format lib test integration_test`) |
| `flutter analyze --fatal-infos` | 0 issue |
| `flutter test --coverage` | 67 test lulus, cakupan baris 79,5 % |
| `flutter build appbundle --release` | AAB 53.0 MB |
| `flutter build apk --release --split-per-abi --target-platform android-arm64` | APK 19.1 MB |
| `flutter build apk --release` tanpa `google-services.json` | lulus (dibuktikan dengan memindahkan file konfigurasi sementara) |
| `flutter build appbundle --release` tanpa `google-services.json` | lulus — `bundleRelease` 60,9 s, AAB 53.0 MB (parity dengan runner CI) |

Signing release dibaca dari environment (`BETA_KEYSTORE_PATH`,
`BETA_KEYSTORE_PASSWORD`, `BETA_KEY_ALIAS`, `BETA_KEY_PASSWORD`) pada
`android/app/build.gradle.kts`. Bila nilai itu tidak ada — mesin lokal maupun CI
— build memakai debug key supaya artefak tetap bisa diinstal di perangkat uji.
Keystore, password, dan token tidak pernah disimpan di repository maupun di log.

## Konfigurasi Firebase

- Paket: `firebase_core`, `firebase_crashlytics` 5.4.1, `firebase_analytics` 12.6.1.
- `android/settings.gradle.kts` menambahkan `com.google.firebase.crashlytics` 3.0.8.
  Versi 2.9.9 gagal pada Gradle 9.3.1 (`groovy/util/XmlSlurper`), temuan ini
  didokumentasikan di [`docs/ai-log-analysis.md`](docs/ai-log-analysis.md).
- Plugin `google-services` dan `crashlytics` hanya diterapkan bila
  `android/app/google-services.json` ada. File itu tidak masuk repository,
  sehingga CI tetap dapat membangun APK/AAB tanpa konfigurasi Firebase.
- `lib/main.dart` memasang `FlutterError.onError` dan
  `PlatformDispatcher.instance.onError` setelah `Firebase.initializeApp()`,
  khusus build non-debug. Mode debug tetap memakai handler bawaan agar error
  development tidak masuk dashboard dan tetap tampil di konsol.

## Telemetry yang dicatat

Katalog event ada di `lib/telemetry/beta_telemetry.dart` dan seluruh parameter
dilewatkan `sanitizeEventParameters()` lebih dulu: hanya `num`, `bool`, dan
`String` pendek (maks. 32 karakter) yang tidak mengandung pola data pribadi
(email, nomor telepon, NIK/NIM, alamat) yang dikirim.

| Event | Parameter | Arti |
| --- | --- | --- |
| `beta_app_opened` | — | Build beta dijalankan (dicatat di `main()` hanya pada build non-debug) |
| `beta_note_saved` | `screen_name` | Pengguna menyimpan catatan dari layar notes; judul catatan tidak dikirim |
| `beta_ai_answer_received` | `source` (`model`/`cache`), `length` | Jawaban AI diterima dan dari mana asalnya; isi pertanyaan/jawaban tidak dikirim |
| `beta_telemetry_verified` | `screen_name` | Tombol verifikasi pada halaman Diagnostik Beta ditekan |

Halaman **Diagnostik Beta** (`/diagnostik-beta`, diakses dari beranda)
menampilkan paket, versi, build number, mode build, status telemetry, dan
menyediakan tiga aksi verifikasi: kirim event Analytics, catat error non-fatal,
dan crash fatal (khusus perangkat uji).

`Test`: `test/beta_telemetry_test.dart` memastikan parameter mencurigakan dibuang
dan `test/chat_screen_test.dart` memastikan event AI hanya membawa sumber dan
panjang jawaban, bukan teks pengguna.

## Distribusi

- **Google Play Console (internal testing):** tidak tersedia pada akun praktikum,
  jadi track internal belum dipakai. Langkah yang akan dijalankan bila akses
  tersedia tercatat pada `docs/release-report.md` bagian keterbatasan.
- **Jalur yang benar-benar dipakai:** artefak APK/AAB hasil build lokal disimpan
  dengan checksum, lalu APK release 1.2.0+3 diinstal pada perangkat uji dan alur
  utama diperiksa di perangkat tersebut. Ini distribusi privat satu tester, bukan
  distribusi track Play.

## Pemantauan dan triage

- Crash non-fatal dan fatal dikirim ke Crashlytics; laporan crash dari build
  release diunggah pada siklus hidup berikutnya sehingga verifikasi dilakukan
  dengan mengirim error, menutup aplikasi, lalu membukanya kembali.
- Kedua laporan uji sudah terlihat di dashboard Crashlytics dengan versi
  `1.2.0 (2003)` pada Oppo CPH2473 / Android 14, dan difoto sebagai
  `screenshots/09-crashlytics-issues.png` serta
  `screenshots/10-crashlytics-nonfatal-detail.png`. Nilai, waktu, stack trace,
  dan custom key dicatat di
  [`docs/firebase-dashboard-evidence.md`](docs/firebase-dashboard-evidence.md).
  Nama event `beta_*` juga **sudah terverifikasi di dashboard Analytics**: GA4
  Realtime overview property `campus-notify-561a2` menampilkan
  `beta_telemetry_verified` 80 (64 %) dan `beta_app_opened` 15, difoto sebagai
  `screenshots/12-analytics-realtime-events.png` (nilai lengkap di
  `docs/firebase-dashboard-evidence.md` §5.1). Sebelum 05:05 WIB bukti ini belum
  bisa diambil karena unggah Analytics dari Play Services perangkat uji selalu
  `net::ERR_CONNECTION_REFUSED`, di Wi‑Fi maupun LTE, padahal host yang sama
  terbuka dari Chrome di HP yang sama. Penyebabnya Private DNS
  `dns.adguard.com` pada jalur Play Services; setelah pemilik perangkat
  mematikannya, batch antrean 8.273 byte langsung terunggah dengan respons `204`
  (`docs/telemetry-logcat-evidence.md` §6–6.1). Dugaan ini sempat saya nyatakan
  gugur lewat kueri DNS-over-TLS mandiri yang tidak mewakili `Cronet`, jadi
  koreksinya ikut dicatat. `screenshots/11-analytics-events.png` dipertahankan
  sebagai bukti percobaan yang gagal, bukan sebagai bukti hasil.
- Data agregat (crash-free sessions, jumlah terdampak, versi) dipakai sebagai
  sinyal, bukan bukti tunggal; setiap temuan dicocokkan dengan stack trace dan
  langkah reproduksi sebelum kesimpulan ditulis.
- Keputusan tahan/lanjut distribusi beserta alasannya ada di
  `docs/release-report.md`.

## Penggunaan AI

Catatan lengkap (konteks log yang disamarkan, hipotesis AI, dan cara
verifikasinya) ada di [`docs/ai-log-analysis.md`](docs/ai-log-analysis.md).
Ringkasnya: AI dipakai untuk menyusun draf konfigurasi Gradle, memeriksa
kegagalan task `uploadCrashlyticsMappingFileRelease`, dan merapikan struktur
laporan rilis. Semua saran diverifikasi lewat build nyata, hasil test, dan
`adb logcat` — tidak ada klaim dashboard yang diambil dari jawaban AI.

## Refleksi

**Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
Commit kandidat yang diketahui lulus analisis/test, artefak AAB dengan checksum
dan versi/build yang tercantum, bukti instalasi pada perangkat uji, hasil alur
utama (login, catatan, AI), satu crash non-fatal dan satu event Analytics yang
benar-benar muncul di dashboard, serta catatan tester yang sudah disamarkan.
Selama dashboard belum menunjukkan laporan dari build tersebut, distribusi tidak
diperluas.

**Bagaimana memutuskan menahan atau melanjutkan rilis?**
Bandingkan sinyal agregat dengan dampak alur utama. Crash pada alur login,
penyimpanan catatan, atau kebocoran data pribadi ke telemetry = tahan
distribusi, perbaiki, naikkan build number, dan ulangi verifikasi. Isu di luar
alur utama dengan jumlah terdampak kecil = lanjut dengan catatan dan batas
pengujian. Keputusan ditulis beserta bukti dan penanggung jawabnya.

**Data apa yang tidak perlu dikirim ke layanan monitoring?**
Isi catatan, isi percakapan AI, kunci API Gemini, email/NIM/NIK, nomor telepon,
alamat, token sesi, identifier perangkat, URL privat, dan log berisi payload
login. Yang dikirim hanya nama event, sumber, nama layar, dan ukuran agregat.
Stack trace pun tidak boleh memuat nilai tersebut, karena itu telemetry dibungkus
`sanitizeEventParameters()` dan error uji memakai pesan buatan.

## Struktur folder

```text
14-week-14-deployment-monitoring/
  docs/
    release-report.md            bukti distribusi, hasil uji, temuan, keputusan
    firebase-dashboard-evidence.md  nilai dashboard Crashlytics + Analytics
    telemetry-logcat-evidence.md bukti adb logcat dari perangkat uji
    ai-log-analysis.md           konteks log yang disamarkan + verifikasi saran AI
  lib/
    telemetry/          katalog event, sanitizer, implementasi Firebase/Noop
    providers/          betaTelemetryProvider + informasi build
    features/telemetry/ halaman Diagnostik Beta
  screenshots/          bukti perangkat uji dan dashboard
```

## Cara menjalankan

```text
cd 14-week-14-deployment-monitoring
flutter pub get
flutter test
flutter run --release        # perlu android/app/google-services.json
```
