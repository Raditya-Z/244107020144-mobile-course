# Threat model — campus_notify 1.2.0+3 (Minggu 15)

Objek analisis: aplikasi `campus_notify` di folder ini, salinan identik dari
kandidat rilis bertag `v1.2.0` (commit baseline `710fba6`; `diff -rq` terhadap
`lib/`, `test/`, `integration_test/`, `pubspec.yaml`, `pubspec.lock` folder
Minggu 14 = identik). Platform yang dianalisis: **Android** (perangkat uji OPPO
CPH2473 / Android 14). iOS dan web ada di project tetapi tidak dipakai untuk
distribusi, jadi tidak dianalisis sebagai jalur serangan produksi.

Metode: empat pertanyaan dari modul (apa yang dilindungi, siapa yang berpotensi
menyalahgunakan, bagaimana jalur serangannya, kontrol apa yang tersedia),
dipetakan ke OWASP Mobile Top 10 (2024) lalu dinilai dengan kombinasi
*likelihood* × *impact*. Semua lokasi file:baris di bawah ini benar-benar ada di
folder ini dan bisa dicek ulang dengan `grep`.

## 1. Skala penilaian

| Skala | Definisi pada aplikasi ini |
| --- | --- |
| Kemungkinan: Tinggi | Tercapai dengan alat yang sudah ada di tangan penyerang biasa: `adb` + USB debugging, satu perangkat yang pernah digenggam, atau membongkar APK publik |
| Kemungkinan: Sedang | Butuh kondisi tambahan: perangkat di-*root*, mengekstrak cadangan, atau posisi jaringan (MITM) |
| Kemungkinan: Rendah | Butuh kerja lintas-sesi atau akses ke backend yang tidak dikendalikan mahasiswa |
| Dampak: Tinggi | Sesi orang lain dapat dipakai, kunci API orang lain terekspos, atau isi catatan orang lain terbaca |
| Dampak: Sedang | Kebocoran metadata/teks sebagian, atau kerusakan yang bisa dipulihkan dengan rotasi |
| Dampak: Rendah | Tidak menyentuh data pribadi maupun kredensial |

Risiko awal = Kemungkinan × Dampak, dengan aturan sederhana: Tinggi×apa saja
atau Sedang×Tinggi = **Tinggi**; Sedang×Sedang atau Tinggi×Rendah = **Sedang**;
sisanya **Rendah**.

## 2. Aset, ancaman, kontrol, dan risiko awal

### A1 — Token sesi (access + refresh)

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | Kunci `access_token` / `refresh_token` di `flutter_secure_storage` ([token_store.dart:9-10](../lib/features/auth/data/services/token_store.dart#L9)); sisip `Authorization: Bearer` per permintaan ([api_client.dart:16-20](../lib/data/api_client.dart#L16)); refresh otomatis saat 401 ([api_client.dart:26-47](../lib/data/api_client.dart#L26)) |
| Klasifikasi data | Terbatas (kredensial) |
| Ancaman & OWASP | Pencurian sesi pada perangkat yang di-*root* atau lewat cadangan (M9, M1); token yang ikut tertulis ke log/clipboard (M6) |
| Penyerang | Pemilik perangkat yang memasang kembali aplikasinya; siapa pun dengan `adb`; penyerang fisik atas HP hilang |
| Kontrol yang sudah ada | Penyimpanan lewat Keystore/Keychain, bukan file biasa; **tidak ada `SharedPreferences` sama sekali** di `lib/` (`grep -rn "SharedPreferences" lib` = 0 hasil); token lokal dibersihkan saat logout ([auth_provider.dart:47-50](../lib/providers/auth_provider.dart#L47)); refresh yang gagal menghapus token ([api_client.dart:45-47](../lib/data/api_client.dart#L45)) |
| Celah yang terlihat | Token uji dibentuk dari email: `'mock-access-for-$email'` ([auth_repository_impl.dart:17-18](../lib/features/auth/data/repositories/auth_repository_impl.dart#L17)) sehingga identitas menempel di nilai yang disimpan dan dikirim sebagai header. `clear()` memakai `deleteAll()` ([token_store.dart:26-28](../lib/features/auth/data/services/token_store.dart#L26)) dan ikut menghapus aset A2. Tidak ada panggilan pencabutan sesi ke server saat logout |
| Kemungkinan / Dampak / Risiko awal | Sedang / Tinggi / **Tinggi** |

### A2 — Kunci API Gemini milik pengguna

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | Kunci atas nama `ai_api_key` di secure storage ([ai_key_store.dart:14](../lib/ai/ai_key_store.dart#L14), [ai_storage.dart:12](../lib/ai/ai_storage.dart#L12)); dikirim sebagai header `x-goog-api-key` ([ai_service.dart:314-316](../lib/ai/ai_service.dart#L314)); tampilan tersembunyi `AIza…` ([ai_key_store.dart:39-45](../lib/ai/ai_key_store.dart#L39)) |
| Klasifikasi data | Terbatas |
| Ancaman & OWASP | Kunci terekspos lewat log, tangkapan layar, atau perangkat di-*root* (M1, M6); penyalahgunaan kuota tagihan pemilik kunci |
| Penyerang | Seperti A1, ditambah aplikasi lain yang bisa membaca clipboard pada versi Android lama |
| Kontrol yang sudah ada | Kunci tidak ditanam di kode maupun aset (diisi pengguna, tidak ada konstanta kunci di `lib/`); kolom input `obscureText` + `enableSuggestions: false` + `autocorrect: false` ([ai_settings_screen.dart:182-187](../lib/features/ai/presentation/pages/ai_settings_screen.dart#L182)); kunci tidak pernah ditaruh di URL ([ai_service.dart:306-312](../lib/ai/ai_service.dart#L306)); pesan gagal tidak memuat kunci ([ai_failures.dart:30-36](../lib/ai/ai_failures.dart#L30)) |
| Celah yang terlihat | Tidak ada proteksi layar (`FLAG_SECURE`) sehingga nilai yang sedang diketik atau hasil mask dapat tertangkap screenshot; penghapusan A1 ikut menghapus kunci ini tanpa konfirmasi |
| Kemungkinan / Dampak / Risiko awal | Sedang / Tinggi / **Tinggi** |

### A3 — Isi catatan (judul + badan) di `notes.db`

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | Berkas `notes.db`, tabel `notes` dengan kolom `title TEXT NOT NULL`, `body TEXT NOT NULL` ([notes_database.dart:5-18](../lib/features/notes/data/services/notes_database.dart#L5)) |
| Klasifikasi data | Konfidensial (teks bebas pengguna; pada praktik bisa memuat NIM, nomor, alamat) |
| Ancaman & OWASP | Pembacaan data pada perangkat yang di-*root* atau lewat cadangan yang tidak dibatasi (M9, M8); data pribadi ikut tersimpan tanpa retensi (M6) |
| Penyerang | Penyerang fisik dengan *root*; siapa pun yang memulihkan cadangan; auditor yang mengekstrak APK data |
| Kontrol yang sudah ada | Data tidak pernah disinkron ke server (tidak ada jalur unggah catatan); sebelum teks keluar ke layanan AI ia melewati `PrivacyGuard.redact()` ([privacy_guard.dart:36-56](../lib/ai/privacy_guard.dart#L36)); telemetry hanya mengirim metadata (`sanitizeEventParameters`, [beta_telemetry.dart:22-41](../lib/telemetry/beta_telemetry.dart#L22)) |
| Celah yang terlihat | Enkripsi at-rest hanya bergantung pada enkripsi disk perangkat; `AndroidManifest.xml` tidak menyatakan `allowBackup` (default aktif) dan tidak punya `dataExtractionRules`/`fullBackupContent`, jadi basis data aplikasi masuk cakupan cadangan (M8) |
| Kemungkinan / Dampak / Risiko awal | Sedang / Tinggi / **Tinggi** |

### A4 — Cache jawaban AI dan riwayat percakapan

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | Kunci `ai_cache` berisi JSON `{prompt_normal: {answer, stored_at}}` di secure storage ([ai_cache.dart:13,40-60](../lib/ai/ai_cache.dart#L13)); pemakai kuota `ai_usage` ([ai_usage_limiter.dart:23](../lib/ai/ai_usage_limiter.dart#L23)); riwayat percakapan hanya di memori (`ChatNotifier.state`) |
| Klasifikasi data | Konfidensial (potongan pertanyaan pengguna + jawaban) |
| Ancaman & OWASP | Retensi tanpa batas dan pengumpulan berlebih (M6); teks yang sudah diredaksi saat kirim tetap tertinggal sebagai kunci cache |
| Penyerang | Seperti A3 |
| Kontrol yang sudah ada | TTL 7 hari dan batas 20 entri ([ai_cache.dart:6-11](../lib/ai/ai_cache.dart#L6)); pertanyaan disanitasi sebelum dipakai sebagai kunci cache ([ai_providers.dart:125,152](../lib/features/ai/presentation/providers/ai_providers.dart#L125)); telemetry AI hanya `source` + `length` ([ai_providers.dart:234-243](../lib/features/ai/presentation/providers/ai_providers.dart#L234)) |
| Celah yang terlihat | Tombol "Salin hasil" menulis teks lengkap ke clipboard ([ai_widgets.dart:126-133](../lib/features/ai/presentation/widgets/ai_widgets.dart#L126)) dan tidak dibersihkan; tidak ada aksi "hapus cache AI" untuk pengguna |
| Kemungkinan / Dampak / Risiko awal | Sedang / Sedang / **Sedang** |

### A5 — Berkas audio rekaman di direktori temp

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | `getTemporaryDirectory()/ai_speech_<epoch>.wav` ([speech_screen.dart:73-78](../lib/features/ai/presentation/pages/speech_screen.dart#L73)), dibaca ulang sebagai byte ([speech_screen.dart:140](../lib/features/ai/presentation/pages/speech_screen.dart#L140)) |
| Klasifikasi data | Konfidensial (suara pengguna; sensitif secara pribadi) |
| Ancaman & OWASP | Retensi data lebih lama dari keperluan (M6); sisa data pada jalur yang jarang diperiksa saat audit |
| Penyerang | Seperti A3; juga alat inspeksi file aplikasi |
| Kontrol yang sudah ada | Berkas berada di sandbox aplikasi, tidak di galeri/unduhan bersama; tidak pernah diunggah selain ke endpoint AI yang diminta pengguna |
| Celah yang terlihat | Tidak ada satu pun pemanggilan hapus pada berkas itu (`grep -n delete` di berkas ini = 0 hasil), jadi rekaman menumpuk di temp sampai sistem membersihkannya |
| Kemungkinan / Dampak / Risiko awal | Rendah / Tinggi / **Sedang** |

### A6 — Token FCM dan payload notifikasi

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | Token dikirim ke `POST /devices` ([push_service.dart:112-128](../lib/messaging/push_service.dart#L112)); payload ditulis ke log di tiga tempat: `debugPrint('Data FCM: ${message.data}')` ([push_service.dart:59](../lib/messaging/push_service.dart#L59)), `debugPrint('Data: ${message.messageId}')` + `debugPrint('Data: ${message.data}')` di *background isolate* ([main.dart:24-26](../lib/main.dart#L24)), dan `debugPrint('Payload klik notifikasi: $value')` ([push_service.dart:158](../lib/messaging/push_service.dart#L158)) |
| Klasifikasi data | Terbatas (token registrasi) + internal (judul/badan pengumuman) |
| Ancaman & OWASP | Data sensitif masuk log (M6, M8); token perangkat dipakai untuk mengirim notifikasi atas nama pengguna; navigasi buta dari payload (M4) |
| Penyerang | Siapa pun dengan akses `adb logcat` ke perangkat (tester, teknisi, atau pemulih HP); MITM bila transport turun ke HTTP |
| Kontrol yang sudah ada | Registrasi device ditolak bila `baseUrl` bukan HTTPS ([push_service.dart:114-121](../lib/messaging/push_service.dart#L114)); rute dari payload divalidasi dengan *allowlist* sebelum navigasi ([push_service.dart:165-179](../lib/messaging/push_service.dart#L165)); komentar eksplisit "jangan log token/header" di jalur kegagalan ([push_service.dart:185-192](../lib/messaging/push_service.dart#L185)) |
| Celah yang terlihat | Niat itu tidak menjangkau tiga baris `debugPrint` di atas: isinya payload mentah, dan pada build debug nilainya terbaca di logcat |
| Kemungkinan / Dampak / Risiko awal | Tinggi / Sedang / **Tinggi** |

### A7 — Artefak rilis dan rantai pasok

| Aspek | Isi |
| --- | --- |
| Lokasi nyata | `android/app/build.gradle.kts` (tipe build `release` hanya mengatur `signingConfig`, tanpa aturan ProGuard/R8 sendiri); `pubspec.yaml`/`pubspec.lock`; `.github/workflows/*.yml` |
| Klasifikasi data | Internal (struktur kode, nama kelas, daftar dependensi) |
| Ancaman & OWASP | APK mudah dibongkar untuk memahami logika dan mencari kredensial tertanam (M7); dependensi usang atau tidak terpelihara (M2); konfigurasi bocor lewat repositori (M8) |
| Penyerang | Peneliti balik arah amatir; penyerang yang mencari paket tiruan; siapa pun yang membaca repo publik |
| Kontrol yang sudah ada | Tidak ada kunci/URL privat di `lib/` — `grep -RIn -E "(api[_-]?key\|secret\|password\|token)" lib` menghasilkan 44 baris dan semuanya nama variabel, nama kunci penyimpanan, atau komentar (0 nilai literal); keystore dan `key.properties` diabaikan Git (`android/.gitignore`); `google-services.json` folder ini juga diabaikan (`.gitignore` baris terakhir); kredensial signing dibaca dari environment ([build.gradle.kts, blok `signingConfigs`](../android/app/build.gradle.kts)) |
| Celah yang terlihat | Build release tidak memakai `--obfuscate`/`--split-debug-info`; `flutter pub outdated` menunjukkan 6 dependensi langsung tertinggal satu versi mayor; satu `google-services.json` masih ter-commit di folder Minggu 6 pada repo publik |
| Kemungkinan / Dampak / Risiko awal | Sedang / Sedang / **Sedang** |

## 3. Ringkasan risiko awal dan prioritas

| Aset | OWASP | Risiko awal | Ditindaklanjuti sebagai |
| --- | --- | --- | --- |
| A6 Token FCM + payload di log | M6, M8 | Tinggi | SEC-003 |
| A1 Token sesi | M9, M1 | Tinggi | SEC-001, SEC-002 |
| A2 Kunci API Gemini | M1, M6 | Tinggi | SEC-002 (efek samping logout), diterima sebagian |
| A3 Isi catatan + cadangan | M9, M8 | Tinggi | SEC-004 |
| A5 Audio temp | M6 | Sedang | SEC-007 |
| A4 Cache AI + clipboard | M6 | Sedang | diterima dengan justifikasi (lihat risk register) |
| A7 Artefak + rantai pasok | M7, M2, M8 | Sedang | SEC-005, SEC-006 |

Urutan penanganan mengikuti modul: prioritas tinggi dulu, lalu uji ulang supaya
perbaikan tidak merusak alur utama. Keputusan menerima risiko dan alasannya ada
di [`risk-register.md`](risk-register.md); temuan, bukti, dan status per item ada
di [`security-review.md`](security-review.md).

## 4. Batas analisis ini

- Tidak ada backend kampus milik sendiri. `AuthRepositoryImpl` menghasilkan token
  tiruan dan `DEVICES_API_BASE_URL` kosong pada build uji, jadi kontrol yang
  seharusnya ada di server (otorisasi per objek, *rate limiting*, pencabutan
  refresh token, rotasi kunci) hanya bisa dinilai sebagai "belum ada", bukan
  diuji terhadap perilaku server nyata.
- Pengujian dilakukan pada aplikasi dan perangkat milik sendiri. `run-as` hanya
  berfungsi pada build *debug* aplikasi ini; tidak ada emulator *root* di mesin
  ini, jadi klaim "bisa dibaca setelah di-*root*" ditulis sebagai konsekuensi
  yang diketahui umum, bukan sebagai hasil eksploitasi yang saya capai.
- MobSF tidak terpasang, jadi pemeriksaan statis memakai alat bawaan
  (`unzip`/`aapt`/`grep`) dan hasilnya dicatat seadanya di `security-review.md`.
- Tidak ada data pribadi asli yang dipakai sebagai objek pengujian; semua isi
  catatan dan log yang dikutip di dokumen ini adalah data uji buatan.
