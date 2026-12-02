# Analisis log berbantuan AI — Minggu 14

Dokumen ini mencatat konteks log yang diberikan ke AI, bagian yang disamarkan,
hipotesis yang dihasilkan, dan cara hipotesis itu diverifikasi. Sesuai modul,
token, kunci API, email, identifier perangkat, URL privat, dan payload sensitif
tidak ikut dikirim.

## 1. Log yang disamarkan

Excerpt `adb logcat` dari build release 1.2.0+3 pada perangkat uji
(serial `[disamarkan]`, `org_id` `[disamarkan]`, paket tetap karena
merupakan applicationId yang ada di source):

```text
D FirebaseSessions: Dependency to CRASHLYTICS added.
I FirebaseCrashlytics: Initializing Firebase Crashlytics 20.1.1 for com.example.campus_notify
I FirebaseInitProvider: FirebaseApp initialization successful
I FirebaseCrashlytics: Saved version control info
D FirebaseSessions: Fetched settings: {"settings_version":3,"cache_duration":176184,
  "features":{"collect_logged_exceptions":true,"collect_reports":true,
  "collect_analytics":false,...},
  "app":{"status":"activated","update_required":false,"report_upload_variant":2,
  "native_report_upload_variant":2},
  "fabric":{"org_id":"[disamarkan]","bundle_id":"com.example.campus_notify"},
  "app_quality":{"sessions_enabled":true,"sampling_rate":1,
  "session_timeout_seconds":1800}}
```

Excerpt kegagalan build (Gradle):

```text
FAILURE: Build failed with an exception.
* What went wrong:
Execution failed for task ':app:uploadCrashlyticsMappingFileRelease'.
> groovy/util/XmlSlurper
BUILD FAILED in 3m 34s
```

## 2. Pertanyaan ke AI dan hipotesisnya

Pertanyaan: *penyebab task `uploadCrashlyticsMappingFileRelease` gagal dengan
`groovy/util/XmlSlurper` pada Gradle 9.3.1 + AGP 9.1.1, dan apa langkah
verifikasinya?*

Hipotesis yang diajukan AI:

1. Plugin Gradle Crashlytics 2.9.9 masih memakai kelas Groovy lama yang tidak
   tersedia di classpath Gradle 9, jadi versi baru plugin perlu dicoba.
2. Alternatif: mematikan unggah mapping file karena build Flutter ini tidak
   mengaktifkan R8/minify, sehingga mapping tidak dibutuhkan.
3. Hipotesis lemah: kegagalan karena `google-services.json` tidak ada — perlu
   dicek lebih dulu, karena kegagalan terjadi pada task upload mapping, bukan
   pada task validasi konfigurasi Firebase.

## 3. Verifikasi

| Hipotesis | Cara verifikasi | Hasil |
| --- | --- | --- |
| Versi plugin lama tidak kompatibel Gradle 9 | Ganti `com.google.firebase.crashlytics` 2.9.9 → 3.0.8 di `android/settings.gradle.kts`, jalankan ulang `flutter build appbundle --release` | Build sukses, AAB 53.0 MB |
| Mapping upload bisa dimatikan | Tidak dipakai; solusi versi plugin sudah terbukti, sehingga konfigurasi tambahan dihindari | — |
| Masalahnya `google-services.json` | Build CI-parity tanpa `google-services.json` (plugin diterapkan kondisional) | Tidak relevan; kegagalan lama hilang setelah ganti versi |

Kesimpulan diterima hanya setelah build ulang menghasilkan artefak, bukan dari
jawaban AI saja.

## 4. Temuan lingkungan lain

- `gen_snapshot` (engine android-x64-release) sempat ditolak Windows
  Application Control. Verifikasi: biner dijalankan langsung
  (`gen_snapshot --version` → keluaran Dart SDK) lalu build diulang dan
  tahap AOT lolos. Tidak ada perubahan kebijakan yang dilakukan.
- Flutter memberi peringatan bahwa `firebase_core`, `firebase_analytics`, dan
  `firebase_crashlytics` masih menerapkan Kotlin Gradle Plugin, sementara
  `android.builtInKotlin=false`. Diperiksa di `android/gradle.properties` dan
  dicatat sebagai risiko pada bagian "langkah berikutnya".

## 5. Kasus kedua: event Analytics dibuat tapi tidak sampai ke GA4

Log yang dianalisis (potongan `logcat -v time FA:V FA-SVC:V`, identifier perangkat
dan `ga_screen_id` dihapus):

```
V FA-SVC: Logging event: origin=app,name=beta_telemetry_verified,
          params=Bundle[{screen_name=diagnostics, ga_event_origin(_o)=app, ...}]
D FA-SVC: Uploading events. Elapsed time since last upload attempt (ms): 505
W FA-SVC: Network upload failed. Will retry later. code, error: 0,
          klse: Exception in CronetUrlRequest: net::ERR_CONNECTION_REFUSED,
          ErrorCode=7, InternalErrorCode=-102, Retryable=false
```

Pertanyaan: *apa hipotesis yang membuat event hilang sebelum dashboard, dan
bagaimana masing-masing diuji dari alat yang tersedia?*

| Hipotesis AI | Uji | Hasil |
| --- | --- | --- |
| Event tertahan karena mode debug Analytics | `getprop debug.firebase.analytics.app` | kosong — event tercatat sebagai data produksi |
| Koneksi/resolusi lama tersimpan di proses GMS | `am force-stop com.google.android.gms` lalu kirim ulang | tetap `ERR_CONNECTION_REFUSED` |
| Wi‑Fi kantor memblokir host Analytics | `dumpsys connectivity` saat pengiriman | jaringan aktif sudah `MOBILE[LTE]`; kegagalan identik, jadi hipotesis jaringan tunggal **gugur** |
| Private DNS `dns.adguard.com` memblokir domain tracker | kueri DNS-over-TLS langsung ke resolver perangkat (`185.113.30.30:853`, `2a10:50c0:6565::ad:853`) | `rcode=0`, 8 alamat `172.217.11x.4` — dugaan ini **saya gugurkan dengan keliru**: uji mandiri tidak mewakili cara `Cronet` memakai resolver yang sama |
| Hanya paket aplikasi ini | bandingkan `FA-SVC` paket lain (`com.heytap.pictorial`) | gagal dengan error yang sama — masalah ada di jalur unggah Play Services perangkat, bukan di aplikasi |
| Kode aplikasi salah memanggil Analytics | test unit `test/beta_telemetry_test.dart` + logcat `Logging event` | `logEvent` terpanggil dengan parameter tersanitasi — kode tidak terbukti jadi penyebab |

Kesimpulan diterima hanya setelah hipotesis diuji satu per satu dengan perintah
dan pembandingnya, bukan dari dugaan AI. Tidak ada perubahan kode yang dibuat
karena kasus ini memang bukan cacat aplikasi. Penyebabnya terbukti di perangkat:
setelah pemilik mematikan Private DNS pada 05:05 WIB, antrean event terunggah
dengan respons `204` dan GA4 Realtime menampilkan `beta_telemetry_verified`
(`telemetry-logcat-evidence.md` §6.1, `firebase-dashboard-evidence.md` §5.1).
Sisa keterbatasannya tetap dicatat di `release-report.md` bagian 5, 6, dan 8.
