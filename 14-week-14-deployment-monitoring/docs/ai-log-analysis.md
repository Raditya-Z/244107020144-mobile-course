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
