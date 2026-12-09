# Week 15 — Secure Mobile Development

Folder ini berisi aplikasi `campus_notify` (kelanjutan Minggu 14) yang ditinjau
keamanannya secara sistematis: threat model, security review dengan bukti nyata,
hardening kode dan konfigurasi, uji regresi, serta risk register untuk risiko
yang tersisa. Acuan modul:
[15 - Secure Mobile Development](https://jti-polinema.github.io/flutter-codelab/15-minggu-15-secure-mobile-development/index.html).

## Tujuan dan ruang lingkup

- Memetakan aset dan ancaman aplikasi ke OWASP Mobile Top 10 (2024)
  ([`docs/threat-model.md`](docs/threat-model.md)).
- Menemukan dan membuktikan masalah keamanan pada kode, manifest, penyimpanan,
  log, dan artefak rilis ([`docs/security-review.md`](docs/security-review.md)).
- Memperbaiki temuan berprioritas tinggi dan sedang, lalu membuktikan hasilnya
  lewat test, pemeriksaan statis, dan uji runtime di perangkat sendiri.
- Mencatat risiko sisa dan keputusan menerima risiko
  ([`docs/risk-register.md`](docs/risk-register.md)).

Ruang lingkup: aplikasi Flutter `campus_notify` versi `1.2.0+3` pada perangkat
uji OPPO CPH2473 (Android 14). Tidak ada backend kampus nyata; autentikasi masih
tiruan. Pengujian hanya dilakukan pada aplikasi dan perangkat sendiri, tanpa
data pribadi asli.

## Ringkasan hasil

| Aspek | Hasil |
| --- | --- |
| Temuan | 7 (SEC-001–SEC-007) dengan bukti runtime debug/`run-as`, statis APK, dan tangkapan layar |
| Diperbaiki | 6 temuan: SEC-001, SEC-002, SEC-003, SEC-004, SEC-005, SEC-007 |
| Diterima terdokumentasi | SEC-006 (konfigurasi Firebase + izin `AD_ID`) — keputusan di risk register |
| Test baru | 10 test (total **77 test lulus**) |
| Build rilis | APK arm64 18,4 MB dengan `--obfuscate --split-debug-info=build/debug-info` |
| Verifikasi runtime | APK release terpasang, alur catatan berjalan, logcat tanpa baris payload, `run-as` ditolak |

Temuan dan perbaikannya:

| ID | Temuan | Perbaikan | Bukti setelah |
| --- | --- | --- | --- |
| SEC-001 | Token tiruan memuat email dan dapat diprediksi | Token `Random.secure()` 64 heksadesimal, tanpa email | Pola `mock-access-for` pada `libapp.so` = 0; test pola token |
| SEC-002 | Logout `deleteAll()` ikut menghapus kunci AI | `clear()` hanya menghapus access/refresh token | Kunci AI tetap ada setelah logout (screenshot 06); test secure storage |
| SEC-003 | Payload FCM/route/error ditulis `debugPrint` ke logcat release | `debugLog()` dijaga `kDebugMode`, payload diringkas jadi jumlah field | Logcat release kosong saat alur dijalankan; test `safe_logging` |
| SEC-004 | `notes.db` + backup terbuka | `allowBackup=false`, `fullBackupContent=false`, `dataExtractionRules` | Atribut terverifikasi di APK; test manifest |
| SEC-005 | Release tanpa obfuscation | Build CI memakai `--obfuscate --split-debug-info` | `NotesPage` pada `libapp.so` = 0; simbol terpisah |
| SEC-006 | `google-services.json` di riwayat Minggu 6, izin `AD_ID` | Tidak diubah (butuh akses konsol); diterima + syarat produksi | Keputusan dan justifikasi di `risk-register.md` |
| SEC-007 | WAV rekaman tertinggal di cache | `deleteFileQuietly()` setelah byte dibaca | `run-as ... ls cache` kosong setelah dua siklus rekam |

## Verifikasi yang dijalankan

Pada folder ini:

```text
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64 \
  --obfuscate --split-debug-info=build/debug-info
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format` (lib/test/integration_test) | lulus |
| `flutter analyze --fatal-infos` | 0 issue |
| `flutter test` | **77 test lulus** (67 baseline + 10 baru) |
| Build APK release terobfuskasi | lulus, 18,4 MB, simbol di `build/debug-info/` |
| `aapt2 dump xmltree` APK release | `allowBackup=false`, `fullBackupContent=false`, `dataExtractionRules` aktif |
| Uji runtime release | Diagnostik Beta menunjukkan `Mode build: release` (screenshot 07); catatan tersimpan (screenshot 08) |
| Logcat release | `adb logcat -d -s flutter:V` kosong; 0 kemunculan string payload/route |
| `run-as` pada APK release | ditolak (`package not debuggable`) |

## Struktur folder

```text
15-week-15-secure-mobile-development/
  README.md
  docs/
    threat-model.md      aset A1–A7, ancaman, kontrol, risiko awal
    security-review.md   temuan SEC-001–SEC-007 + bukti sebelum/sesudah
    risk-register.md     risiko sisa dan keputusan menerima risiko
  lib/
    core/safe_logging.dart   debugLog() + describeFcmPayload()
    core/file_cleanup.dart   deleteFileQuietly()
    features/auth/data/services/token_store.dart   clear() terbatas
    features/auth/data/repositories/auth_repository_impl.dart   token acak
    messaging/push_service.dart   log payload diringkas
    features/ai/presentation/pages/speech_screen.dart   hapus WAV temp
  android/app/src/main/AndroidManifest.xml          allowBackup=false
  android/app/src/main/res/xml/data_extraction_rules.xml
  test/               10 test keamanan baru
  screenshots/        bukti perangkat yang sudah disamarkan (02–08)
```

Workflow CI tambahan ada di repo root:
[`.github/workflows/week15-secure-ci.yml`](../.github/workflows/week15-secure-ci.yml)
(format, analyze, test, build release terobfuskasi, unggah APK + simbol).

## Cara menjalankan

```text
cd 15-week-15-secure-mobile-development
flutter pub get
flutter test
flutter run --release        # perlu android/app/google-services.json lokal
```

`android/app/google-services.json` di-ignore Git; salin dari folder Minggu 14
secara lokal bila ingin menjalankan fitur Firebase. Untuk membangun artefak
rilis, gunakan perintah `flutter build` pada bagian verifikasi di atas.

## Penggunaan AI

AI dipakai sebagai asisten review dan penyusun draf perbaikan. Setiap saran
diverifikasi lewat kode aktual, `flutter analyze`, test, pembacaan `adb`/`run-as`
pada build debug, `grep -a` pada `libapp.so`, dan uji runtime APK release.
Tidak ada nilai kredensial, data pribadi, atau isi catatan asli yang dikirim ke
AI; konteks yang dipakai hanya potongan kode dan keluaran uji dengan data palsu.

Saran yang muncul saat review dan **tidak** diambil setelah verifikasi:

| Saran | Alasan ditolak |
| --- | --- |
| Mengganti autentikasi tiruan dengan JWT + backend nyata | Tidak ada server milik sendiri; di luar lingkup praktikum. Dicatat sebagai syarat produksi di risk register |
| Certificate pinning untuk Gemini/domain pihak ketiga | Domain tidak dikendalikan dan pinning tanpa rencana rotasi berisiko memutus akses; aplikasi belum memakai API kampus nyata |
| Enkripsi `notes.db` dengan SQLCipher | Butuh dependensi baru, kunci turunan, dan migrasi; diterima sebagai risiko sisa dengan kompensasi backup tertutup |
| Menghapus `google-services.json` dari riwayat Git | Riwayat publik sudah terlanjur ada; menghapus commit tidak membatalkan kebocoran. Dipilih restriksi/rotasi sebelum produksi |

## Refleksi

**Risiko keamanan apa yang paling berdampak pada aplikasi ini dan mengapa?**
Kebocoran kredensial lewat saluran yang dianggap sepele: payload notifikasi dan
route yang dicetak ke logcat, token sesi yang dapat diprediksi, serta kunci AI
yang ikut terhapus atau tersimpan tanpa kendali. Dampaknya langsung ke sesi dan
data pengguna lain, dan jalurnya mudah dicapai (log publik, pembongkaran APK).
Karena itu SEC-001–SEC-004 dikerjakan lebih dulu.

**Kontrol mana yang gagal atau belum ada, dan bagaimana prioritasnya?**
Gagal: redaksi log di build release, cakupan `deleteAll()` saat logout, aturan
backup, dan pembersihan file audio. Belum ada: pencabutan sesi di server,
enkripsi database, proxy kunci AI, dan pemeriksaan dependensi otomatis.
Prioritas mengikuti likelihood × impact: empat temuan severity Tinggi
(SEC-001–004) lebih dulu, lalu dua sedang (SEC-005, SEC-007); SEC-006 ditunda
karena membutuhkan akses konsol Firebase/Play dan nilainya bukan rahasia server.

**Bagian mana dari hasil AI yang ditolak setelah verifikasi, dan apa alasannya?**
Lihat tabel "Penggunaan AI": backend JWT penuh, certificate pinning pihak
ketiga, SQLCipher, dan penghapusan riwayat Git ditolak karena di luar lingkup,
tidak dapat diverifikasi di lingkungan ini, atau tidak benar-benar menghilangkan
risiko. Perbaikan yang diambil adalah yang bisa dibuktikan dengan test dan
perangkat sendiri.

**Risiko sisa apa yang diterima, dan dengan justifikasi apa?**
SEC-006, database catatan tanpa enkripsi, ketiadaan pencabutan sesi server,
kunci AI yang dipakai dari klien, cache/clipboard AI tanpa retensi otomatis, dan
penandatanganan APK praktikum dengan debug key. Semuanya dicatat beserta
kompensasi dan syarat berubahnya di [`docs/risk-register.md`](docs/risk-register.md).

## Batasan

- Tidak ada backend nyata, sehingga pencabutan token, rotasi refresh, dan
  otorisasi server tidak dapat diuji; hanya dinilai sebagai "belum ada".
- Pesan FCM nyata tidak dikirim saat uji release karena konsol Firebase tidak
  dapat diakses; ketiadaan log payload dibuktikan lewat logcat release kosong
  dan test unit.
- MobSF tidak terpasang; pemeriksaan statis memakai `unzip`, `aapt2`, dan
  `grep -a` pada `libapp.so`.
- Semua email, nomor telepon, judul catatan, dan kunci AI pada dokumen serta
  tangkapan layar adalah data palsu buatan.
