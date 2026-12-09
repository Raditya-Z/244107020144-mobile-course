# Security review — campus_notify 1.2.0+3 (Minggu 15)

Review ini mencatat kondisi **sebelum** perbaikan. Setiap temuan punya bukti yang
benar-benar diambil pada 9 Desember 2026 dari aplikasi di folder ini (kode
identik dengan kandidat rilis Minggu 14, lihat `threat-model.md` bagian awal).
Tidak ada temuan yang ditulis tanpa bukti, dan bagian yang tidak bisa dibuktikan
pada perangkat ini dicatat sebagai keterbatasan di bagian 4.

## 1. Lingkungan dan cara membuktikan

| Item | Nilai |
| --- | --- |
| Perangkat | OPPO CPH2473, Android 14 (SDK 34), layar 720×1600 |
| Build yang diuji runtime | APK **debug** arm64 dari folder ini (`flutter build apk --debug --target-platform android-arm64`), dipasang dengan `adb install -r`; dipakai karena `run-as` hanya tersedia pada build debug |
| Catatan build | `android/app/google-services.json` disalin lokal dari Minggu 14 (file ini di-ignore Git pada baris 51 `.gitignore`); tanpa file itu `main()` berhenti di `Firebase.initializeApp()` |
| Artefak yang dianalisis statis | APK release `14-week-14-deployment-monitoring/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` — dibangun dari source yang sama dengan folder ini |
| Akun uji | `uji.sec@example.test` / kata sandi uji lokal; semua isi catatan, kunci AI, dan nomor telepon pada bukti adalah **data palsu buatan** |
| Alat | `adb` (logcat, run-as, screencap), `unzip` + `grep -a` untuk `libapp.so`, `aapt2` 36.0.0 untuk AndroidManifest |
| Tanggal | 9 Desember 2026, 21:37–21:47 WIB |

Tiga jalur bukti yang dipakai:

1. **Runtime debug + `run-as`** — membaca berkas privat aplikasi
   (`shared_prefs/`, `databases/`, `cache/`) apa adanya, tanpa root.
2. **Statis dari APK release** — `grep -a` pada `lib/arm64-v8a/libapp.so` dan
   `aapt2 dump` pada manifest; mewakili artefak yang benar-benar dirilis.
3. **Tangkapan layar perangkat** di `screenshots/` (02–08).

## 2. Ringkasan temuan

| ID | Temuan singkat | Aset | Kemungkinan | Dampak | Severity | Status |
| --- | --- | --- | --- | --- | --- | --- |
| SEC-001 | Token sesi tiruan yang dapat diprediksi dan memuat email, tertanam di biner release | A1 | Sedang | Tinggi | **Tinggi** | Terbuka |
| SEC-002 | Logout memakai `deleteAll()` (ikut menghapus kunci AI) tanpa pencabutan sesi/rotasi refresh | A1, A2 | Sedang | Tinggi | **Tinggi** | Terbuka |
| SEC-003 | Payload FCM, route notifikasi, dan pesan error ditulis `debugPrint` ke logcat build release | A6 | Tinggi | Sedang | **Tinggi** | Terbuka |
| SEC-004 | `notes.db` menyimpan judul catatan sebagai teks biasa; tidak ada `allowBackup=false`/`dataExtractionRules` | A3 | Sedang | Tinggi | **Tinggi** | Terbuka |
| SEC-005 | Build release tanpa `--obfuscate`/`--split-debug-info`; nama kelas dan string sensitif terbaca dari `libapp.so` | A7 | Sedang | Sedang | **Sedang** | Terbuka |
| SEC-006 | `google-services.json` ter-commit di Minggu 6; dependensi menarik izin iklan (AD_ID); tidak ada pemeriksaan dependensi di CI | A7 | Sedang | Sedang | **Sedang** | Terbuka |
| SEC-007 | Rekaman suara `ai_speech_*.wav` tertinggal di cache setelah transkripsi (tanpa pemanggilan hapus) | A5 | Rendah | Tinggi | **Sedang** | Terbuka |

Skala kemungkinan/dampak sama dengan `threat-model.md` bagian 1. Status
"Terbuka" berarti belum ada perbaikan pada commit ini; perbaikan dan uji
ulangnya dicatat di Fase 4–5 dan `risk-register.md`.

## 3. Rincian temuan

### SEC-001 — Token sesi tiruan yang dapat diprediksi dan memuat email

| Field | Isi |
| --- | --- |
| Temuan | Nilai access/refresh token dibentuk dari email pengguna (`'mock-access-for-$email'`, `'mock-refresh-for-$email'`) dan dikirim sebagai `Authorization: Bearer`. Pola string ini ikut tertanam di biner release sehingga dapat dibaca dari APK publik. |
| Bukti | Kode: [auth_repository_impl.dart:17-18](../lib/features/auth/data/repositories/auth_repository_impl.dart#L17). Statis: `grep -a -o -E "mock-access-for-\|mock-refresh-for-" libapp.so` pada APK release Minggu 14 mengembalikan `1 mock-access-for-` dan `1 mock-refresh-for-`. Runtime: token tersimpan **terenkripsi** di `shared_prefs/FlutterSecureStorage.xml` (nilai base64 ciphertext, `grep -c mock-access shared_prefs/*.xml` = 0 untuk semua file), jadi kelemahan ada pada **nilai** token, bukan pada penyimpanannya. |
| Dampak | Siapa pun yang tahu email korban dapat menebak token; token berlaku tanpa kedaluwarsa karena backend tiruan tidak memvalidasi. Untuk rilis nyata, pola ini setara kredensial yang dapat dipalsukan. |
| Kemungkinan | Sedang — butuh pembongkaran APK atau `run-as` pada build debug, keduanya alat umum. |
| Severity | Sedang × Tinggi = **Tinggi** |
| Mitigasi | Hapus token tiruan dari jalur rilis: hasilkan token acak `Random.secure()` yang tidak memuat email, atau (untuk rilis nyata) ambil token dari backend. Tambahkan test yang menolak token berisi `@`. |
| Status | Diperbaiki — lihat bagian 6. |

### SEC-002 — Logout menghapus seluruh secure storage dan tidak mencabut sesi

| Field | Isi |
| --- | --- |
| Temuan | `TokenStore.clear()` memanggil `deleteAll()`, sehingga logout ikut menghapus kunci API Gemini milik pengguna. Tidak ada panggilan pencabutan ke server dan refresh token tidak dirotasi. Refresh yang gagal juga memakai `clear()` yang sama. |
| Bukti | Kode: [token_store.dart:26-28](../lib/features/auth/data/services/token_store.dart#L26), [auth_provider.dart:47-50](../lib/providers/auth_provider.dart#L47), [api_client.dart:45-47](../lib/data/api_client.dart#L45). Runtime: sebelum logout, `FlutterSecureStorage.xml` berisi 3 entri (`access_token`, `refresh_token`, `ai_api_key`); UI menampilkan `Kunci tersimpan: ••••1234` ([`screenshots/03-ai-key-masked.png`](../screenshots/03-ai-key-masked.png)). Setelah logout, file menjadi `<map />` (kosong). Setelah login ulang hanya tersisa 2 entri, dan halaman Pengaturan AI tidak lagi menampilkan baris kunci ([`screenshots/04-ai-key-gone-after-relogin.png`](../screenshots/04-ai-key-gone-after-relogin.png)). |
| Dampak | Pengguna kehilangan kunci AI hanya karena logout (gangguan fungsional dan memaksa menempel ulang kunci). Sesi lama tidak pernah dicabut, jadi token yang pernah bocor tetap berlaku sampai hilang sendiri. |
| Kemungkinan | Sedang — kondisi logout wajar terjadi; pencabutan tidak mungkin diuji karena tidak ada backend. |
| Severity | **Tinggi** (aset A1 berisiko Tinggi; efek samping A2 terbukti) |
| Mitigasi | Ganti `deleteAll()` dengan hapus per kunci (`access_token`, `refresh_token`), tambahkan `clearKey()` terpisah untuk AI, dan sediakan hook `POST /auth/logout` (atau catat batasan bila backend tidak ada) plus rotasi refresh saat 401. |
| Status | Diperbaiki — lihat bagian 6. |

### SEC-003 — Payload FCM dan route notifikasi ditulis ke log

| Field | Isi |
| --- | --- |
| Temuan | Empat lokasi menulis data dinamis ke log tanpa syarat mode: payload FCM (`Data FCM: ${message.data}`), payload background isolate (`Data: ${message.data}`), payload klik notifikasi, dan route tujuan navigasi. `debugPrint` tetap aktif pada build release, dan logcat dapat dibaca tanpa root. |
| Bukti | Kode: [push_service.dart:58-59](../lib/messaging/push_service.dart#L58), [push_service.dart:158](../lib/messaging/push_service.dart#L158), [main.dart:24-26](../lib/main.dart#L24), [main.dart:92](../lib/main.dart#L92). Statis: template string `Data FCM: `, `Payload klik notifikasi: `, `Pesan background diterima: `, dan `Navigasi ke route: ` semuanya ada di `libapp.so` APK release. Runtime: `adb logcat -d --pid=<pid>` membaca baris `E/AndroidRuntime` milik aplikasi tanpa root (tertangkap 21:38 saat build 32-bit gagal dimuat). |
| Dampak | Siapa pun dengan akses `adb` (tester, teknisi servis, pemulih HP) dapat membaca judul/badan pengumuman dan tujuan navigasi; pada build debug, payload lengkap terlihat. |
| Kemungkinan | Tinggi — `adb logcat` adalah alat standar; tidak butuh root pada perangkat ini. |
| Severity | Tinggi × Sedang = **Tinggi** |
| Mitigasi | Bungkus semua `debugPrint` data dinamis dengan `if (kDebugMode)`; ganti isi log menjadi metadata non-sensitif (mis. `messageId` pendek atau tipe event), pertahankan log error hanya berupa `runtimeType`. |
| Status | Diperbaiki — lihat bagian 6. |

### SEC-004 — Isi catatan tersimpan sebagai teks biasa dan ikut cakupan cadangan

| Field | Isi |
| --- | --- |
| Temuan | `notes.db` (SQLite) menyimpan judul catatan apa adanya. Manifest tidak menyatakan `android:allowBackup`, `android:dataExtractionRules`, maupun `android:fullBackupContent`, sehingga nilai default (backup aktif) berlaku dan basis data ikut tercadang. |
| Bukti | Runtime: catatan uji berjudul `081234567890` dan `UjiKeamananW15` dibuat lewat UI ([`screenshots/02-notes-list-plaintext-titles.png`](../screenshots/02-notes-list-plaintext-titles.png)); `adb exec-out run-as com.example.campus_notify cat databases/notes.db` lalu `grep -a -o -E "081234567890\|UjiKeamananW15\|CREATE TABLE notes"` mengembalikan ketiganya dari berkas 20.480 byte (`-rw-------`). Statis: `aapt2 dump xmltree` pada APK release tidak menemukan atribut `allowBackup`, `dataExtractionRules`, `fullBackupContent`, `networkSecurityConfig`, atau `usesCleartextTraffic`; `minSdk=24`, `targetSdk=36`. |
| Dampak | Catatan (bisa memuat nomor, NIM, alamat) terbaca oleh proses dengan akses sandbox atau dari berkas cadangan; tidak ada lapisan enkripsi aplikasi di atas SQLite. |
| Kemungkinan | Sedang — butuh build debug + `adb`, atau jalur cadangan. |
| Severity | Sedang × Tinggi = **Tinggi** |
| Mitigasi | Set `android:allowBackup="false"` + `dataExtractionRules`/`fullBackupContent` yang mengecualikan `notes.db` pada perangkat yang mendukung, dan dokumentasikan keputusan enkripsi SQLite (mis. SQLCipher) sebagai langkah lanjutan bila data dianggap Terbatas. |
| Status | Diperbaiki — lihat bagian 6. |

### SEC-005 — Build release tanpa obfuscation

| Field | Isi |
| --- | --- |
| Temuan | Seluruh pipeline memakai `flutter build apk/appbundle --release` tanpa `--obfuscate --split-debug-info`, dan `android/app/build.gradle.kts` tidak mengaktifkan minify. Nama kelas Dart dan string internal tetap terbaca. |
| Bukti | Workflow: `.github/workflows/flutter-ci.yml:32-33` dan `.github/workflows/android-beta.yml:58` tidak memuat flag obfuscate. Statis: `grep -a -o -E "NotesPage\|_BetaDiagnosticsPageState" libapp.so` mengembalikan `1 NotesPage` dan `1 _BetaDiagnosticsPageState`; pola `mock-access-for-` juga terbaca (lihat SEC-001). |
| Dampak | Penyerang dapat memetakan alur, menemukan nama kelas, dan mencari string sensitif dengan usaha minimal; memperbesar dampak temuan lain (SEC-001, SEC-003). |
| Kemungkinan | Sedang — pembongkaran APK publik dengan `unzip`/`grep`. |
| Severity | **Sedang** |
| Mitigasi | Tambahkan `--obfuscate --split-debug-info=build/debug-info` pada kedua workflow dan simpan berkas simbol sebagai artefak CI (bukan di repo); aktifkan `isMinifyEnabled`/`shrinkResources` untuk release bila tidak mengganggu Firebase. |
| Status | Diperbaiki — lihat bagian 6. |

### SEC-006 — Konfigurasi Firebase ter-commit dan efek samping dependensi

| Field | Isi |
| --- | --- |
| Temuan | Satu `google-services.json` masih ter-commit di folder Minggu 6 pada repo publik. Dependensi Firebase menarik izin `com.google.android.gms.permission.AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, dan `ACCESS_ADSERVICES_AD_ID` ke manifest gabungan. Tidak ada langkah pemeriksaan dependensi (mis. `flutter pub outdated`/audit) di CI. |
| Bukti | `git ls-files \| grep -i google-services` → `06-week-6-authentication-security-fcm/campus_notify/android/app/google-services.json`. `aapt2 dump permissions` pada APK release: 11 izin gabungan (termasuk tiga izin ads di atas), sedangkan manifest sumber hanya mendeklarasikan 3 (`POST_NOTIFICATIONS`, `INTERNET`, `RECORD_AUDIO`). `ci.yml`/`flutter-ci.yml` tidak memuat langkah audit; `pubspec.lock` ada dan ikut ter-commit (kontrol positif). |
| Dampak | API key Firebase (konfigurasi klien) terekspos di riwayat repo; izin iklan yang tidak dipakai fitur apa pun melemahkan prinsip minimisasi data dan bisa memicu pertanyaan review Play. |
| Kemungkinan | Sedang — info tersedia bagi siapa pun yang membaca repo. |
| Severity | **Sedang** |
| Mitigasi | Rotasi atau batasi API key Firebase dan hapus file dari riwayat (atau tandai sebagai konfigurasi contoh), dokumentasikan izin yang tidak dapat dihindari dari SDK, dan tambahkan `flutter pub outdated` (non-blocking) ke CI. |
| Status | Terbuka — belum termasuk perbaikan Fase 4; keputusan ada di `risk-register.md`. |

### SEC-007 — Rekaman suara tertinggal di direktori cache

| Field | Isi |
| --- | --- |
| Temuan | Layar Suara menulis `getTemporaryDirectory()/ai_speech_<epoch>.wav`, membaca ulang isinya, tetapi tidak pernah menghapus berkasnya setelah transkripsi gagal maupun berhasil. |
| Bukti | Kode: penulisan di [speech_screen.dart:73-78](../lib/features/ai/presentation/pages/speech_screen.dart#L73), pembacaan byte di [speech_screen.dart:140](../lib/features/ai/presentation/pages/speech_screen.dart#L140), tanpa pemanggilan `delete`. Runtime: merekam 2 detik lalu berhenti ([`screenshots/05-speech-recording.png`](../screenshots/05-speech-recording.png)); `run-as ... ls -la cache` menampilkan `ai_speech_1796827444222.wav` — 332.204 byte, tetap ada setelah alur transkripsi selesai (gagal karena kunci AI palsu). |
| Dampak | Rekaman suara pengguna menumpuk di sandbox sampai dibersihkan sistem; pada perangkat yang diaudit/di-*root*, isinya bisa dipulihkan. |
| Kemungkinan | Rendah — butuh akses sandbox/cadangan. |
| Severity | **Sedang** |
| Mitigasi | Hapus berkas di blok `finally` setelah byte dibaca (atau setelah transkripsi selesai), dan tambahkan test yang memverifikasi tidak ada `ai_speech_*.wav` tersisa. |
| Status | Diperbaiki — lihat bagian 6. |

## 4. Kontrol yang terbukti bekerja (jangan dirusak saat perbaikan)

1. **Token dan kunci API tidak pernah disimpan sebagai teks biasa.** Setelah
   login, `shared_prefs/FlutterSecureStorage.xml` hanya berisi ciphertext
   base64 untuk `access_token`, `refresh_token`, dan `ai_api_key`;
   `grep -c mock-access shared_prefs/*.xml` = 0 di semua berkas.
2. **Tidak ada `SharedPreferences` di `lib/`** (`grep -rn "SharedPreferences" lib`
   = 0 hasil), jadi tidak ada jalur penyimpanan token yang tidak terenkripsi.
3. **Tidak ada URL `http://` di `lib/`**; `baseUrl` default memakai HTTPS, dan
   registrasi device ditolak bila bukan HTTPS ([push_service.dart:114-121](../lib/messaging/push_service.dart#L114)).
4. **Payload notifikasi tidak dieksekusi sebagai navigasi bebas**: route
   divalidasi lewat allowlist sebelum dipakai ([push_service.dart:165-179](../lib/messaging/push_service.dart#L165)).
5. **Dio tidak memasang logging interceptor**, sehingga header `Authorization`
   dan `x-goog-api-key` tidak tercetak oleh klien HTTP.

## 5. Keterbatasan

- `run-as` hanya berlaku untuk build debug; bukti runtime diambil dari build
  debug dengan source identik. Artefak release dianalisis statis (`libapp.so`,
  manifest), bukan dengan root atau hook runtime.
- Tidak ada emulator ber-root dan MobSF tidak terpasang; klaim "data terbaca
  setelah root" tidak diuji sebagai eksploitasi, hanya disimpulkan dari berkas
  yang memang dapat dibaca `run-as` + enkripsi disk perangkat.
- Jalur cadangan tidak diuji ke Google Drive; temuan SEC-004 tentang backup
  bersandar pada atribut manifest yang absen (default aktif) dan dokumentasi
  Android, bukan hasil pemulihan nyata.
- Pencabutan sesi dan rotasi refresh (SEC-002) tidak dapat diuji karena tidak
  ada backend; nilainya dinilai dari kode klien.
- Semua data bukti (email uji, nomor `081234567890`, kunci `AIzaFAKE-…`,
  catatan `UjiKeamananW15`) adalah data palsu; tidak ada data pribadi asli,
  token asli, atau kunci API asli yang masuk ke dokumen, log, atau tangkapan
  layar.

## 6. Perbaikan Fase 4 dan bukti setelah

Perbaikan dikerjakan pada 9 Desember 2026 setelah bukti "sebelum" di bagian 3
diambil. Semua test dijalankan pada folder ini.

Ringkasan pemeriksaan akhir:

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | lulus |
| `flutter analyze --fatal-infos` | 0 issue |
| `flutter test` | **77 test lulus** (67 baseline + 10 test baru) |
| `flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/debug-info` | lulus, APK 18,4 MB, simbol `build/debug-info/app.android-arm64.symbols` |
| `aapt2 dump xmltree` APK release | `allowBackup=false`, `fullBackupContent=false`, `dataExtractionRules=@xml/data_extraction_rules` |

| ID | Perbaikan | Test baru | Bukti setelah |
| --- | --- | --- | --- |
| SEC-001 | `AuthRepositoryImpl` memakai `_opaqueToken()` (`Random.secure()`, 32 byte → 64 heksadesimal); email tidak lagi masuk ke token | `test/auth_token_security_test.dart` (3 test: pola opaque, tanpa `@`, dua login berbeda, refresh bukan pola lama) | `grep -a -c "mock-access-for" libapp.so` pada APK release **= 0** (sebelum: 1) |
| SEC-002 | `TokenStore.clear()` menghapus hanya `access_token` dan `refresh_token`, bukan `deleteAll()` | `test/token_store_clear_test.dart` (kunci `ai_api_key` tetap ada) | Logout pada perangkat: `FlutterSecureStorage.xml` hanya menyisakan `ai_api_key`; setelah login ulang halaman Pengaturan AI masih menampilkan `Kunci tersimpan: ••••1234` ([`screenshots/06-ai-key-survives-logout.png`](../screenshots/06-ai-key-survives-logout.png)) |
| SEC-003 | `lib/core/safe_logging.dart`: `debugLog()` hanya menulis saat `kDebugMode`; payload FCM dicatat sebagai `payload_fields=<jumlah>` lewat `describeFcmPayload()`, route log memakai `uri.path` yang sudah divalidasi, payload klik hanya `runtimeType` | `test/safe_logging_test.dart` (nilai payload tidak pernah muncul di string log) | Runtime build release (Fase 5): `adb logcat -d -s flutter:V` kosong dan `grep` string payload/route di logcat = 0 setelah alur catatan dijalankan |
| SEC-004 | `AndroidManifest.xml`: `allowBackup=false`, `fullBackupContent=false`, `dataExtractionRules=@xml/data_extraction_rules`; berkas aturan mengecualikan `database`, `sharedpref`, `file`, `external` dari cloud backup dan device transfer | `test/android_manifest_security_test.dart` | Atribut terverifikasi pada APK hasil build (tabel di atas) dan pada APK debug terpasang |
| SEC-005 | Workflow baru `.github/workflows/week15-secure-ci.yml` membangun dengan `--obfuscate --split-debug-info=build/debug-info` dan mengunggah simbol sebagai artefak `week15-debug-symbols` | `test/android_manifest_security_test.dart` (grep workflow) | `grep -a -c "NotesPage" libapp.so` pada APK release **= 0** (sebelum: 1); simbol hanya ada di `build/debug-info/` |
| SEC-007 | `lib/core/file_cleanup.dart` (`deleteFileQuietly`) dipanggil tepat setelah byte WAV dibaca di `_stop()` | `test/file_cleanup_test.dart` (berkas terhapus; path kosong/hilang tidak melempar error) | Rekam 2 detik lalu berhenti: `run-as ... ls cache` kosong setelah dua siklus rekam; berkas lama sebelum perbaikan (332.204 dan 64.044 byte) dihapus manual sebelum uji ulang |

### Fase 5 — verifikasi runtime build rilis terobfuskasi

APK hasil build Fase 4 (`--obfuscate --split-debug-info=build/debug-info`,
18,4 MB, dokumentasi simbol di `build/debug-info/app.android-arm64.symbols`)
dipasang menimpa build debug dengan `adb install -r`. Pemasangan berhasil:
`versionName=1.2.0`, `versionCode=3`, `lastUpdateTime=2026-12-09 22:07:12`
(data aplikasi sebelumnya tetap utuh).

| Pemeriksaan runtime | Hasil |
| --- | --- |
| Aplikasi terbuka | Layar "Login berhasil" tampil normal; tidak ada crash di logcat |
| Halaman Diagnostik Beta | `Mode build: release`, versi 1.2.0, build number 3 ([`screenshots/07-release-build-diagnostics.png`](../screenshots/07-release-build-diagnostics.png)) |
| Alur catatan | Buka Catatan, simpan judul uji `UjiRilisW15`, catatan muncul di daftar ([`screenshots/08-notes-flow-release.png`](../screenshots/08-notes-flow-release.png)) |
| `run-as` pada APK release | Ditolak: `run-as: package not debuggable: com.example.campus_notify` |
| Logcat selama alur | `adb logcat -c` sebelum alur; setelah alur `adb logcat -d -s flutter:V` kosong dan `grep -c "Data FCM\|Payload klik\|Route valid\|Pesan background diterima"` = **0** |

Catatan: tidak ada pesan FCM nyata yang dikirim selama uji release karena
proyek Firebase tidak bisa diakses dari sini (`google-services.json` hanya
salinan lokal, di-ignore Git). Yang dibuktikan runtime adalah tidak ada satu
pun jalur `debugPrint` yang menulis ke logcat pada build release; pada build
debug, baris-baris tersebut muncul seperti didokumentasikan di bagian 3
(SEC-003).

Catatan jujur:

- Perbaikan SEC-003 membuat **nilai** payload tidak pernah diformat ke log;
  label seperti `Data FCM: ` masih ada di tabel string biner, tetapi tidak
  ada jalur yang menulisnya pada build release karena badan `debugLog()`
  dijaga `kDebugMode`. Pembuktian runtime pada APK release dilakukan di Fase 5.
- SEC-002 belum menambahkan pencabutan sesi ke server karena tidak ada backend
  (`AuthRepositoryImpl` tiruan); yang diperbaiki adalah kebocoran efek samping
  logout ke kunci AI dan penguncian cakupan hapus.
- SEC-006 (API key Firebase dan izin ads) sengaja tidak diubah pada Fase 4;
  tindak lanjutnya membutuhkan akses ke konsol Firebase/Play, bukan perubahan
  kode, dan diputuskan di `risk-register.md`.
