# Bukti dashboard Firebase (Crashlytics)

Proyek Firebase: `campus-notify` (`campus-notify-561a2`), aplikasi
`com.example.campus_notify`. Dashboard dibuka pada 3 Desember 2026 sekitar
01:00 WIB setelah laporan dari perangkat uji diunggah. Rentang filter:
**Last 7 days (Nov 27 – Dec 3)**, status issue **Open**.

Halaman: `crashlytics/app/android:com.example.campus_notify/issues`

## 1. Ringkasan metrik

| Metrik dashboard | Nilai |
| --- | --- |
| Crash-free users | 0 % |
| Crash-free sessions | 75 % |
| Trends — Crashes | 1 event, 1 user |
| Trends — Non-fatals | 1 event, 1 user |
| Trends — ANRs | belum ada data (`- - -`) |
| Jumlah issue terbuka | 2 (1 crash fatal, 1 non-fatal) |

Angka crash-free 0 % / 75 % wajar untuk pengujian satu perangkat: penguji
sengaja memicu satu crash fatal, jadi crash-free bukan target yang dikejar pada
build uji — yang dikejar adalah laporan sampai ke dashboard dengan versi benar.

## 2. Issue fatal (crash uji)

| Field | Nilai dari dashboard |
| --- | --- |
| Issue ID | `45b59f…` (45b59fba349f72448c906657a990826a) |
| Judul | `f2.run` — `io.flutter.plugins.firebase.crashlytics.FirebaseCrashlyticsTestCrash - This is a test crash caused by calling .crash() in Dart.` |
| Subtitle | `com.example.campus_notify` / `r8-map-id-d92aa464…ad22:8` |
| Status | **Fresh issue** — "This issue first appeared today" |
| Dampak | "This issue has 1 crash event affecting 1 user" |
| Total events by version | **1.2.0 (2003)** — 1 |
| Devices | 100 % Oppo |
| Operating systems | 100 % Android 14 |
| Event summary | App version `1.2.0 (2003)`, OS android `14`, Model `CPH2473`, Date `Dec 3, 2026, 12:48:59 AM` |
| Stack trace | `Fatal Exception: io.flutter.plugins.firebase.crashlytics.FirebaseCrashlyticsTestCrash` → `f2.run (r8-map-id-…:8)` → `android.os.Handler.handleCallback (Handler.java:958)` → `com.android.internal.os.ZygoteInit.main (ZygoteInit.java:1049)`, "Show all 37 threads" |

Waktu dashboard (00:48:59) sama persis dengan baris `AndroidRuntime` pada
`docs/telemetry-logcat-evidence.md` §4, jadi laporan dashboard dan log perangkat
saling mengonfirmasi.

## 3. Issue non-fatal (error uji dari halaman Diagnostik Beta)

| Field | Nilai dari dashboard |
| --- | --- |
| Issue ID | `601b1a…` (601b1a3e318d3b439066de5215dd8ece) |
| Judul | `_BetaDiagnosticsPageState._recordNonFatalError` — `io.flutter.plugins.firebase.crashlytics.FlutterError - Bad state: Verifikasi Crashlytics build beta` |
| Lokasi | `package:campus_notify/features/telemetry/presentation/pages/beta_diagnostics_page.dart:41` |
| Dampak | "This issue has 1 non-fatal event affecting 1 user" |
| Total events by version | **1.2.0 (2003)** — 1 |
| Devices / OS | 100 % Oppo / 100 % Android 14 |
| Event summary | App version `1.2.0 (2003)`, OS android `14`, Model `CPH2473`, Date `Dec 3, 2026, 12:43:35 AM` |
| Stack trace | `Non-fatal Exception: io.flutter.plugins.firebase.crashlytics.FlutterError` → `_BetaDiagnosticsPageState._recordNonFatalError (beta_diagnostics_page.dart:41)` → `_InkResponseState.handleTap (ink_well.dart:1281)` → `GestureRecognizer.invokeCallback (recognizer.dart:362)` → `GestureBinding._handlePointerDataPacket (binding.dart:310)` |
| Keys | `beta_verification = true`, `flutter_error_exception = Bad state: Verifikasi Crashlytics build beta` |

Butir **Keys** adalah bukti bahwa `setCustomKey('beta_verification','true')`
terkirim dan isinya hanya penanda uji, bukan data pribadi. Tidak ada field email,
nomor telepon, NIM, token, atau payload login pada stack trace, keys, maupun
event summary.

## 4. Kecocokan versi dan build

Dashboard menampilkan `1.2.0 (2003)` untuk kedua issue, dan
`adb shell dumpsys package com.example.campus_notify` menampilkan
`versionName=1.2.0`, `versionCode=2003`. Artinya laporan yang sampai benar-benar
berasal dari APK kandidat rilis yang diinstal, bukan dari build debug.

Catatan: `2003` adalah hasil skema `versionCode` pada build `--split-per-abi`
(1000 × ABI arm64 + build number 3). Build AAB untuk Play memakai skema
versionCode yang berbeda, jadi angka ini tidak dibandingkan langsung dengan AAB.

## 5. Analytics

Tangkapan layar dashboard Crashlytics sudah diambil dan tersimpan:

| Berkas | Isi |
| --- | --- |
| `screenshots/09-crashlytics-issues.png` | Daftar 2 issue terbuka (Crash `f2.run` + Non-fatal `_BetaDiagnosticsPageState._recordNonFatalError`) dengan kolom versi `1.2.0` |
| `screenshots/10-crashlytics-nonfatal-detail.png` | Detail issue non-fatal: waktu `Dec 3, 2026, 12:43:35 AM` dan stack trace `beta_diagnostics_page.dart:41` |
| `screenshots/11-analytics-events.png` | Halaman Analytics → Events (laporan GA4 "Events: Event name", rentang Last 28 days Nov 5 – Dec 2, 2026). Yang terlihat hanya judul laporan dan grafik kosong — tabel nama event tidak dirender, jadi berkas ini adalah bukti percobaan, **bukan** bukti event `beta_*` |

Status verifikasi event Analytics (dicatat apa adanya, belum terverifikasi):

| Percobaan | Hasil |
| --- | --- |
| Halaman Analytics → Events di Firebase console | laporan GA4 dimuat dalam iframe `analytics.google.com`; pada viewport Browser bawaan (696×473) iframe hanya 640×341 dan tabel event tidak dirender |
| Laporan GA4 "Events: Event name" (Last 28 days) | halaman terbuka tetapi area report kosong; laporan standar GA4 untuk custom event memang bisa tertahan hingga ±24 jam setelah event pertama |
| Laporan GA4 "Realtime overview" | ter-render, menunjukkan **Active users in last 30 minutes = 0** — wajar, event beta dikirim 00:31–00:48 dan diperiksa ±01:30, sudah keluar jendela 30 menit |
| Firebase **DebugView** | belum dijalankan; butuh perangkat uji terhubung (saat pemeriksaan terakhir `adb devices` kosong) |
Yang sudah terbukti untuk Analytics tetap: SDK aktif pada build release (logcat
`FA: App measurement initialized`), event dikirim dengan parameter bersih
(`sanitizeEventParameters()` + test), dan halaman Diagnostik Beta menampilkan
konfirmasi pengiriman. Yang belum: nama event `beta_*` terlihat di laporan
dashboard.

Rencana pengisian bukti Analytics: sambungkan perangkat uji → `adb shell setprop
debug.firebase.analytics.app com.example.campus_notify` → buka aplikasi dan picu
event `beta_telemetry_verified` → potret DebugView sebagai
`screenshots/12-analytics-debugview.png`. Berkas itu belum ada, jadi tampilan
nama event di dashboard belum diklaim terverifikasi.

