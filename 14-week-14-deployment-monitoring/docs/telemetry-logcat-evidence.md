# Bukti telemetry dari perangkat uji

Sumber: `adb logcat` pada build release `1.2.0+3` (APK arm64, versionCode 2003)
di OPPO CPH2473 / Android 14, 3 Desember 2026. Identifier yang tidak perlu
(session UUID Crashlytics, UID Android, `org_id`) disamarkan; `applicationId`
dipertahankan karena sudah ada di source.

## 1. Inisialisasi Crashlytics dan Analytics saat aplikasi dibuka

```text
00:44:21.281 D FirebaseSessions: Dependency to CRASHLYTICS added.
00:44:21.298 I FirebaseCrashlytics: Initializing Firebase Crashlytics 20.1.1 for com.example.campus_notify
00:44:21.309 D FirebaseSessions: Subscriber CRASHLYTICS registered.
00:44:21.352 I FirebaseCrashlytics: Saved version control info
00:44:21.443 I FA      : App measurement initialized, version: 194006
00:44:21.535 D FirebaseSessions: Notified CRASHLYTICS of new session [disamarkan]
```

## 2. Pengaturan server Crashlytics aktif untuk paket ini

```text
00:31:03.728 D FirebaseSessions: Fetched settings: {"settings_version":3,
  "features":{"collect_logged_exceptions":true,"collect_reports":true, ...},
  "app":{"status":"activated","update_required":false,"report_upload_variant":2,
         "native_report_upload_variant":2},
  "fabric":{"org_id":"[disamarkan]","bundle_id":"com.example.campus_notify"},
  "app_quality":{"sessions_enabled":true,"sampling_rate":1,
                 "session_timeout_seconds":1800}}
```

## 3. Error non-fatal dari halaman Diagnostik Beta

Dikirim lewat tombol **Catat error non-fatal uji**
(`FirebaseCrashlytics.recordError`, `beta_verification=true`).

```text
00:43:35.267 (UI) Error non-fatal dicatat. Laporan diunggah saat aplikasi dijalankan lagi.
00:44:21.458 I TRuntime.CctTransportBackend: Making request to:
             https://crashlyticsreports-pa.googleapis.com/v1/firelog/legacy/batchlog
00:44:23.883 I TRuntime.CctTransportBackend: Status Code: 200
```

## 4. Crash fatal uji dan unggahnya pada peluncuran berikutnya

Dikirim lewat tombol **Crash fatal (perangkat uji saja)** (`crashlytics.crash()`).

```text
00:48:59.272 E AndroidRuntime: io.flutter.plugins.firebase.crashlytics.FirebaseCrashlyticsTestCrash:
             This is a test crash caused by calling .crash() in Dart.
00:48:59.364 D OplusAppStartupMonitor: notifyUnstableAppInfo: Bundle[{reason=crash,
             exceptionMsg=This is a test crash caused by calling .crash() in Dart.,
             exceptionClass=io.flutter.plugins.firebase.crashlytics.FirebaseCrashlyticsTestCrash,
             packageName=com.example.campus_notify, ...}]
00:49:00.513 I FirebaseCrashlytics: Initializing Firebase Crashlytics 20.1.1 for com.example.campus_notify
00:49:00.598 I TRuntime.CctTransportBackend: Making request to:
             https://crashlyticsreports-pa.googleapis.com/v1/firelog/legacy/batchlog
00:49:02.542 I TRuntime.CctTransportBackend: Status Code: 200
```

## 5. Event Analytics yang dihasilkan alur aplikasi

| Waktu | Aksi pada perangkat | Event |
| --- | --- | --- |
| 00:44:21 | Build beta dibuka kembali | `beta_app_opened` |
| 00:43:12 | Tombol **Kirim event Analytics uji** | `beta_telemetry_verified` (`screen_name=diagnostics`) |
| 00:47:05 | Menyimpan catatan "Uji rilis beta" | `beta_note_saved` (`screen_name=notes`) |

Parameter setiap event dilewatkan `sanitizeEventParameters()` lebih dulu, jadi
judul catatan dan isi percakapan AI tidak ikut terkirim.

## 6. Yang belum dibuktikan dari file ini

Status `200` dari endpoint Crashlytics membuktikan laporan diterima layanan,
tetapi bukan tampilan dashboard. Tangkapan layar dashboard (Crashlytics issue,
Analytics event, versi aplikasi) disimpan di `screenshots/` dan status aksesnya
dicatat di `release-report.md`.
