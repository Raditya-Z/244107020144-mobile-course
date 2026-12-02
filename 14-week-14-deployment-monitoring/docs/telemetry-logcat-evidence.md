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

## 6. Unggah Analytics ditolak pada jalur Play Services perangkat uji

Pemeriksaan ulang pada 3 Desember 2026 pukul 04:31–04:37 WIB, setelah properti
GA4 dibuka (`Admin → Data streams`). Prop `debug.firebase.analytics.app` sudah
dikosongkan supaya event masuk data produksi, bukan DebugView.

```
04:36:54.983 V FA-SVC: Logging event: origin=app,name=beta_app_opened,
             params=Bundle[{ga_event_origin(_o)=app, ga_screen_class(_sc)=MainActivity, ...}]
04:36:54.693 V FA-SVC: dsid successfully retrieved, isEmpty: com.example.campus_notify, true
04:37:06.995 V FA-SVC: Logging event: origin=app,name=beta_telemetry_verified,
             params=Bundle[{screen_name=diagnostics, ga_event_origin(_o)=app, ...}]
04:37:07.511 D FA-SVC: Uploading events. Elapsed time since last upload attempt (ms): 505
04:37:07.533 W FA-SVC: Network upload failed. Will retry later. code, error: 0,
             klse: Exception in CronetUrlRequest: net::ERR_CONNECTION_REFUSED,
             ErrorCode=7, InternalErrorCode=-102, Retryable=false
```

Event benar-benar dibuat oleh SDK, tetapi batch unggahnya ditolak koneksi sebelum
sampai ke Google. Pemeriksaan yang sudah dilakukan:

| Hipotesis | Uji | Hasil |
| --- | --- | --- |
| Event masuk mode debug sehingga tidak ke laporan produksi | `adb shell getprop debug.firebase.analytics.app` | kosong; `FA-SVC` mencatat event dengan `origin=app` pada data produksi |
| Proses GMS menyimpan koneksi/resolusi yang rusak | `am force-stop com.google.android.gms` + `com.google.android.gms.unstable`, lalu kirim ulang | tetap `ERR_CONNECTION_REFUSED` |
| Jaringan Wi‑Fi `Dheracya` memblokir host Analytics | `dumpsys connectivity` saat pengiriman: jaringan aktif `network{102} MOBILE[LTE] CONNECTED` | kegagalan yang sama terjadi di LTE, jadi bukan satu jaringan tertentu |
| Host unggah tidak terjangkau perangkat | Chrome di perangkat uji membuka `https://firebasemeasurement-pa.googleapis.com/` | menjawab normal `404. That's an error.` — TCP/TLS tersedia |
| Private DNS `dns.adguard.com` memblokir domain tracker | kueri DNS-over-TLS langsung ke `185.113.30.30:853` dan `2a10:50c0:6565::ad:853` | `rcode=0` dengan 8 alamat `172.217.11x.4` — **kesimpulan "tidak diblokir" ini salah**, lihat bagian 6.1 |
| Hanya aplikasi ini | `FA-SVC` aplikasi sistem lain (`com.heytap.pictorial`) pada periode yang sama | `Network upload failed ... ERR_CONNECTION_REFUSED` juga — jadi seluruh unggah Analytics di perangkat ini gagal |

Kesimpulan sementara saat itu: jalur unggah `Cronet` milik Google Play Services
pada perangkat uji CPH2473 tidak bisa mengirim data Analytics pada kondisi yang
bisa diubah lewat adb (mengubah Private DNS ditolak `SecurityException:
WRITE_SECURE_SETTINGS`). Build release-nya sendiri terbukti menghasilkan event.

## 6.1 Penyelesaian: Private DNS perangkat

Pemilik perangkat mematikan Private DNS dari Setelan pada 05:05 WIB. Tidak ada
perubahan pada aplikasi, artefak, konfigurasi Firebase, maupun jaringan. Setelah
itu unggah langsung berhasil:

```
05:05:44.010 V FA-SVC: Uploading data. app, uncompressed size, data: com.example.campus_notify, 8273,
05:05:44.011 V FA-SVC: Uploading bundle with GmsCore network library. app: com.example.campus_notify
05:05:44.087 V FA-SVC: Gms url request successful. app: com.example.campus_notify, GOOGLE_ANALYTICS
05:05:44.088 V FA-SVC: Network upload successful with code, uploadAttempted: 204, true
05:05:44.091 V FA-SVC: Successful upload. Got network response. code, size: 204, 0
```

Batch 8.273 byte itu adalah antrean event 04:26–04:37 yang sebelumnya selalu
ditolak; total ada 6 unggah `com.example.campus_notify` dengan respons `204`.

Jadi penyebabnya memang Private DNS pada jalur Play Services, dan uji DoT mandiri
di bagian 6 tidak mewakili cara `Cronet` memakai resolver yang sama. Tabel itu
dibiarkan apa adanya sebagai catatan bahwa hipotesis bisa "tergugurkan" hanya
karena alat ujinya tidak setara.

Catatan metode: 05:12–05:13 prop `debug.firebase.analytics.app` sempat dipasang
untuk memastikan jalur unggah hidup (event mode debug langsung terunggah `204`
dalam di bawah 1 detik). Prop dikosongkan lagi pada 05:13 dan `getprop`
terverifikasi kosong; traffic mode debug tidak dihitung di laporan GA4, jadi
bukti dashboard di `firebase-dashboard-evidence.md` §5.1 berasal dari batch
produksi build release.

## 7. Yang belum dibuktikan dari file ini

Status `200` dari endpoint Crashlytics membuktikan laporan diterima layanan,
tetapi bukan tampilan dashboard. Tangkapan layar dashboard (Crashlytics issue,
Analytics event, versi aplikasi) disimpan di `screenshots/` dan status aksesnya
dicatat di `release-report.md`.
