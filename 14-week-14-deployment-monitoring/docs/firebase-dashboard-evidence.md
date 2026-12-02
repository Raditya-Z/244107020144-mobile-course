# Bukti dashboard Firebase (Crashlytics dan Analytics)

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
| `screenshots/12-analytics-realtime-events.png` | GA4 **Realtime overview** property `campus-notify-561a2`: kartu *Event count by Event name* menampilkan `beta_telemetry_verified` 80 (64 %) dan tabel `beta_app_opened` 15, `screen_view` 15, `user_engagement` 10, `session_start` 2, `app_exception` 1; Active users in last 30 minutes = 1 |

Status verifikasi event Analytics: **terverifikasi** pada 3 Desember 2026
05:20 WIB, setelah penyebab kegagalan unggah dibereskan di perangkat.

| Percobaan | Hasil |
| --- | --- |
| Halaman Analytics → Events di Firebase console | laporan GA4 dimuat dalam iframe `analytics.google.com`; pada viewport Browser bawaan (696×473) iframe hanya 640×341 dan tabel event tidak dirender |
| Laporan GA4 "Events: Event name" (Last 28 days) | halaman terbuka tetapi area report kosong; laporan standar GA4 untuk custom event memang bisa tertahan hingga ±24 jam setelah event pertama |
| Laporan GA4 "Realtime overview" sebelum 05:05 | ter-render tetapi **Active users in last 30 minutes = 0** dan "No data available" — saat itu unggah perangkat memang belum pernah berhasil |
| GA4 `Admin → Data streams` | stream Android `com.example.campus_notify` **ada** (ID stream `16047982514`), property `campus-notify-561a2`, akun `410706361`. Sebelum 05:05 statusnya "No data received in past 48 hours." |
| Logcat `FA`/`FA-SVC` sebelum 05:05 | event tercatat dibuat SDK, tetapi unggahnya `net::ERR_CONNECTION_REFUSED` (lihat `telemetry-logcat-evidence.md` bagian 6) |
| Logcat `FA`/`FA-SVC` sesudahnya | 6 unggah `com.example.campus_notify` berhasil: `Gms url request successful … GOOGLE_ANALYTICS` + `Successful upload. Got network response. code, size: 204, 0`, termasuk satu batch 8.273 byte berisi antrean event 04:26–04:37 |
| Laporan GA4 "Realtime overview" 05:20 | **tabel Event count by Event name menampilkan `beta_telemetry_verified`** — difoto sebagai `screenshots/12-analytics-realtime-events.png` |

## 5.1 Nilai yang terlihat di GA4 Realtime overview

Laporan: `Realtime overview`, property `campus-notify-561a2`, segmen `All Users`,
dibuka 3 Desember 2026 ±05:20 WIB.

| Kartu laporan | Nilai dari dashboard |
| --- | --- |
| Active users in last 30 minutes | 1 |
| Active users in last 5 minutes | 0 |
| Active users per minute | dua batang pada titik −15 menit dan −10 menit |
| Event count by Event name (baris #1) | `beta_telemetry_verified` — 80, 64 % |
| Tabel Event count | `beta_telemetry_verified` 80 · `beta_app_opened` 15 · `screen_view` 15 · `user_engagement` 10 · `session_start` 2 · `app_exception` 1 ("1 – 6 of 8") |
| Key events by Event name | `first_open` — 1, 100 % |
| Active users by Audience | `All Users` — 1 |
| Active users by First user source | "No data available" (build dipasang langsung lewat adb, tanpa sumber instalasi Play) |
| Views by Page title and screen name | "No data available" pada jendela Realtime ini; dicatat apa adanya, tidak ditafsirkan sebagai kegagalan karena kartu event sudah menunjukkan nama layar `diagnostics` ikut terkirim |

Angka 80 cocok dengan event `beta_telemetry_verified` yang dikirim build release
dari perangkat uji: ±14 kali pada 04:26–04:37 (saat unggah masih gagal lalu
terkirim dalam batch 05:05:44), 6 pada 05:05, dan 60 pada 05:11. Tidak ada event
yang dibuat dari luar aplikasi — semua lewat tombol **Kirim event Analytics uji**
di halaman Diagnostik Beta.

## 5.2 Koreksi atas dugaan yang sebelumnya saya gugurkan

Dugaan bahwa **Private DNS `dns.adguard.com` di perangkat** memblokir jalur
unggah Play Services sebelumnya saya nyatakan gugur, karena kueri DNS-over-TLS
mandiri ke resolver itu (`185.113.30.30:853`) mengembalikan `rcode=0` dengan 8
alamat. Dugaan itu **salah dicabut**: begitu pemilik perangkat mematikan
Private DNS dari Setelan (05:05 WIB), unggah `com.example.campus_notify`
langsung berhasil `204` tanpa perubahan apa pun pada aplikasi, artefak, atau
jaringan. Kueri DoT dari luar tidak mewakili cara Cronet di dalam Play Services
memakai resolver tersebut, jadi kesimpulannya: **penyebabnya Private DNS pada
jalur Play Services perangkat uji**, bukan kode aplikasi.

Catatan metode: selama ±1 menit (05:12–05:13) prop
`debug.firebase.analytics.app` sempat diaktifkan untuk membuktikan bahwa jalur
unggah sudah hidup. Prop itu sudah dikosongkan lagi (`adb shell getprop` kosong)
dan traffic mode debug/test-device tidak dihitung di laporan GA4, jadi angka
Realtime di atas berasal dari batch produksi build release.

Yang terbukti untuk Analytics sekarang: SDK aktif pada build release, event
dikirim dengan parameter bersih (`sanitizeEventParameters()` + test), laporan
terima (HTTP 204), dan **nama event `beta_*` terlihat di dashboard**.
`screenshots/11-analytics-events.png` tetap hanya bukti percobaan; bukti
sebenarnya `screenshots/12-analytics-realtime-events.png`.

