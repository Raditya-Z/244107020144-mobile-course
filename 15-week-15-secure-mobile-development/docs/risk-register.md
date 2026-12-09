# Risk register — campus_notify 1.2.0+3 (Minggu 15)

Register ini mencatat risiko **sisa** setelah hardening Fase 4–5, keputusan
menerima risiko, dan syarat yang harus dipenuhi bila aplikasi naik ke produksi.
Sumber risikonya adalah [threat-model.md](threat-model.md) (aset A1–A7) dan
[security-review.md](security-review.md) (temuan SEC-001–SEC-007). Skala
kemungkinan/dampak sama dengan threat model bagian 1.

Ringkasan keputusan:

| Status | Jumlah | ID |
| --- | --- | --- |
| Temuan ditutup, sisa risiko rendah | 3 | R-04, R-05, R-07 |
| Diterima untuk lingkup praktikum (sisa sedang) | 5 | R-01, R-02, R-03, R-06, R-08 |
| Diterima dengan syarat sebelum produksi | 1 | R-09 |

## 1. Risiko sisa dan keputusan

| ID | Risiko sisa | Sumber | Severity sisa | Keputusan | Justifikasi ringkas |
| --- | --- | --- | --- | --- | --- |
| R-01 | Token sesi sudah acak dan tidak memuat email, tetapi sesi tetap tidak dapat dicabut di server dan tidak kedaluwarsa | SEC-001, SEC-002 / A1 | Sedang | **Diterima** (lingkup praktikum) | Tidak ada backend kampus; `AuthRepositoryImpl` masih tiruan dan memvalidasi apa pun. Pencabutan/rotasi hanya bermakna bila ada server nyata |
| R-02 | Kunci AI tersimpan terenkripsi di Keystore, tetapi tetap dipakai dari sisi klien dan ikut terkirim ke Gemini | A2 / M1, M6 | Sedang | **Diterima** (lingkup praktikum) | Kunci pada bukti adalah kunci palsu; untuk kunci nyata, klien harus memakai backend perantara. Menaikkan keamanan kunci pengguna membutuhkan layanan server yang tidak tersedia |
| R-03 | `notes.db` masih berupa SQLite teks biasa di penyimpanan privat aplikasi; backup sudah ditutup tetapi perangkat *root* tetap dapat membaca | SEC-004 / A3 | Sedang | **Diterima** (lingkup praktikum) | Enkripsi database (SQLCipher) menambah migrasi dan dependensi baru di luar cakupan minggu ini; `allowBackup=false` + `dataExtractionRules` sudah menutup jalur cadangan/transfer |
| R-04 | Build debug masih menulis ringkasan payload FCM (`payload_fields=<jumlah>`), bukan nilainya | SEC-003 / A6 | Rendah | **Ditutup**, sisa diterima | Ringkasan hanya berisi jumlah field, hanya aktif di debug, dan tidak pernah muncul di release (logcat release = 0 baris) |
| R-05 | Obfuscation menyulitkan pembacaan simbol tetapi bukan enkripsi; string tetap dapat diekstrak | SEC-005 / A7 | Rendah | **Ditutup**, sisa diterima | Modul menegaskan obfuscation bukan kontrol tunggal; tidak ada kredensial asli di biner, jadi nilai yang tersisa hanya label dan nama fitur |
| R-06 | `google-services.json` dari Minggu 6 masih ada di riwayat Git publik; dependensi menarik izin `AD_ID` | SEC-006 / A7 | Rendah | **Diterima** (lingkup praktikum) | Nilai di file itu adalah konfigurasi klien Firebase, bukan rahasia server; `AD_ID` berasal dari `firebase_analytics` dan tidak dipakai untuk iklan. Sebelum produksi: batasi API key per package + SHA di konsol, dan tinjau ulang izin iklan |
| R-07 | Penghapusan WAV temp bersifat *best effort*; bila `delete()` gagal, berkas menunggu pembersihan cache sistem | SEC-007 / A5 | Rendah | **Ditutup**, sisa diterima | Jalur normal sudah menghapus file setelah byte dibaca (terverifikasi dua siklus rekam); kegagalan I/O tidak boleh membuat alur transkripsi gagal |
| R-08 | Cache jawaban AI dan clipboard tidak kedaluwarsa otomatis | A4 / M6 | Sedang | **Diterima** (lingkup praktikum) | Cache berada di direktori privat aplikasi dan terhapus saat data aplikasi dibersihkan; clipboard hanya terisi saat pengguna menekan tombol salin. Rencana final project: masa simpan cache dan bersihkan clipboard setelah ditempel |
| R-09 | Artefak rilis praktikum ditandatangani dengan debug key bila variabel keystore tidak tersedia | A7 | Sedang | **Diterima dengan syarat** | Diperlukan agar APK dapat dipasang pada perangkat uji tanpa membagikan keystore. Untuk distribusi nyata wajib memakai upload key dan `key.properties` di luar repositori |

Tidak ada risiko yang dipindahkan ke pihak ketiga (*transferred*): aplikasi
tidak memakai layanan pihak ketiga yang menanggung risiko ini selain Firebase,
dan konfigurasinya tidak memuat data pribadi pengguna.

## 2. Keputusan menerima risiko

### R-01 / R-02 — Tidak ada pencabutan sesi dan kunci AI dipakai dari klien

**Alasan:** aplikasi berjalan dengan backend tiruan. `AuthRepositoryImpl`
menerbitkan token sendiri dan tidak ada endpoint login/refresh nyata, sehingga
"pencabutan" hanya akan menjadi simulasi tanpa efek keamanan. Hal yang sama
berlaku untuk kunci AI: menyembunyikannya dari klien membutuhkan proxy server
yang meneruskan permintaan ke Gemini.

**Kompensasi yang sudah ada:** token dihasilkan `Random.secure()` (64
heksadesimal, tanpa email), disimpan lewat `flutter_secure_storage`, logout
menghapus hanya token (bukan kunci AI), dan kunci AI hanya ditampilkan
tersamarkan.

**Syarat berubah:** bila backend nyata tersedia, terapkan access token berumur
pendek, rotasi refresh token, pencabutan saat logout/ganti perangkat, dan proxy
kunci AI di server. Risiko ini naik kembali menjadi **Tinggi** bila aplikasi
dipublikasikan tanpa perubahan tersebut.

### R-03 — Database catatan tidak dienkripsi

**Alasan:** enkripsi database membutuhkan perubahan dependensi, kunci turunan
dari secure storage, dan migrasi data; tidak ada data pribadi asli yang dipakai
pada praktikum, dan jalur cadangan sudah ditutup.

**Kompensasi:** `android:allowBackup="false"`, `fullBackupContent="false"`, dan
`dataExtractionRules` yang mengecualikan `database`, `sharedpref`, `file`, dan
`external` dari cloud backup maupun device transfer; `run-as` ditolak pada APK
release. Format catatan saat ini hanya judul (tidak ada isi), sehingga dampak
kebocoran lebih kecil.

**Syarat berubah:** final project yang menyimpan isi catatan/akademik sungguhan
wajib memakai enkripsi at-rest (SQLCipher atau setara).

### R-06 — Artefak Firebase dan izin iklan

**Alasan:** `google-services.json` berisi ID proyek, nomor pengirim, dan API key
klien yang menurut dokumentasi Google memang tertanam di aplikasi; nilainya
bukan kredensial server. Menghapusnya dari riwayat Git tidak membatalkan
kebocoran (riwayat publik sudah terlanjur ada), sedangkan rotasi/restriksi
memerlukan akses konsol Firebase yang tidak tersedia pada akun praktikum.

**Kompensasi:** telemetry hanya mengirim nama event, sumber jawaban AI, dan nama
layar; tidak ada judul catatan, isi AI, kunci API, email, NIM/NIK, nomor
telepon, alamat, maupun identifier perangkat.

**Syarat berubah:** sebelum rilis publik, batasi API key per package name +
SHA-1 rilis di konsol, pertimbangkan menghapus `AD_ID` lewat manifest merger
bila analitik iklan tidak dipakai, dan rotasi konfigurasi bila proyek Firebase
digunakan untuk produksi.

### R-08 — Cache dan clipboard AI

**Alasan:** cache mempercepat fitur AI dan berada di penyimpanan privat
aplikasi; clipboard adalah tindakan eksplisit pengguna. Keduanya belum memiliki
kebijakan retensi karena fitur AI masih dalam tahap praktikum.

**Kompensasi:** tidak ada data pribadi asli pada uji; cache tidak dikirim ke
mana pun; salin hanya terjadi saat tombol salin ditekan.

**Syarat berubah:** final project perlu batas umur cache, tombol hapus cache
yang jelas, dan pembersihan clipboard otomatis setelah ditempel.

## 3. Batas register ini

- Penilaian dilakukan pada 9 Desember 2026 terhadap aplikasi dan perangkat
  sendiri; tidak ada data pribadi asli yang dipakai.
- Uji runtime build release tidak menyertakan pengiriman pesan FCM nyata karena
  konsol Firebase tidak dapat diakses dari lingkungan ini. Ketiadaan log payload
  dibuktikan lewat logcat release yang kosong dan test unit `safe_logging_test`.
- Register ini ditinjau ulang sebelum final project; status setiap temuan dan
  bukti verifikasinya tetap mengacu ke [security-review.md](security-review.md).
