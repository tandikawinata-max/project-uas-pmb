# Breakdown Task Tim — CekJalan (`T01` – `T15`)

Seluruh 15 task dibagi secara **vertikal (UI Screen + Provider + Repository)** untuk 5 anggota tim (masing-masing 3 screen fungsional aktif).

> **Aturan Git:** Kerjakan tiap task di branch terpisah (misal `feat/T04-login-screen`), commit dengan format `<ID-Task>: <deskripsi singkat>`, dan dilarang push langsung ke `main`.

---

## Ringkasan Pembagian Task
- **Tandika (Ketua):** `T01`, `T02`, `T03` — Setup proyek/Flutter/Supabase/docs, Edge Function Gemini Vision, `AboutTeamScreen`, `CvScanScreen`, `CreateReportFormScreen`.
- **Mirna:** `T04`, `T05`, `T06` — Auth & Profil (`LoginScreen`, `RegisterScreen`, `ProfileScreen`).
- **Trisna:** `T07`, `T08`, `T09` — Feed, Pencarian & Riwayat (`HomeFeedScreen`, `SearchFilterScreen`, `MyReportsScreen`).
- **Amel:** `T10`, `T11`, `T12` — Spasial, Peta GPS & Statistik (`MapRadarScreen`, `NearbyReportsScreen`, `AreaSummaryScreen`).
- **Wila:** `T13`, `T14`, `T15` — Detail, Tindak Lanjut Petugas & Offline SQLite (`ReportDetailScreen`, `PetugasFollowUpScreen`, `OfflineDraftScreen`).

---

## Daftar Task Detail

### T01 — Setup Proyek Flutter, Supabase, Docs & `AboutTeamScreen`
- **Penanggung Jawab:** Tandika
- **Status:** `[ ]`
- **File/Folder Utama:** `pubspec.yaml`, `.env.example`, `.gitignore`, `supabase/schema.sql`, `lib/main.dart`, `lib/app.dart`, `lib/core/app_colors.dart`, `lib/core/app_theme.dart`, `lib/models/`, `lib/widgets/app_state_widget.dart`, `lib/widgets/status_badge.dart`, `lib/widgets/primary_button.dart`, `lib/screens/profile/about_team_screen.dart`
- **Acceptance Criteria:**
  - Proyek Flutter terinisialisasi dengan 10 package resmi, `.env` masuk `.gitignore`, dan `supabase/schema.sql` memuat tabel + RLS + bucket `report-images`.
  - Model data inti dan widget state (`loading`, `empty`, `error`) tersedia untuk dipakai seluruh anggota.
  - `AboutTeamScreen` menampilkan informasi CekJalan lingkup Bali dan daftar 5 anggota tim dengan state loading/error yang aman.

### T02 — Edge Function Gemini Vision (`analyze-road`) & `CvScanScreen`
- **Penanggung Jawab:** Tandika
- **Status:** `[ ]`
- **File/Folder Utama:** `supabase/functions/analyze-road/index.ts`, `lib/repositories/road_vision_repository.dart`, `lib/providers/cv_scan_provider.dart`, `lib/screens/report/cv_scan_screen.dart`
- **Acceptance Criteria:**
  - Edge Function `analyze-road` membaca `GEMINI_API_KEY` dari Supabase Secrets (tanpa hardcode) dan mengembalikan `category`, `severity`, dan `summary`.
  - `CvScanScreen` mendukung ambil foto kamera/galeri, kompresi foto via `image_compressor.dart`, dan memanggil `RoadVisionRepository` melalui `CvScanProvider`.
  - Jika CV gagal, timeout, atau offline, UI menampilkan pesan informasi dan tetap mengizinkan pengguna lanjut ke `CreateReportFormScreen` secara manual.

### T03 — Form Pelaporan, GPS & Integrasi Draft pada `CreateReportFormScreen`
- **Penanggung Jawab:** Tandika
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/location_repository.dart`, `lib/repositories/report_repository.dart`, `lib/providers/report_form_provider.dart`, `lib/screens/report/create_report_form_screen.dart`
- **Acceptance Criteria:**
  - Menerima hasil awal CV (atau kosong bila manual) dan menyediakan opsi koreksi manual untuk 3 kategori terkunci, severity (`Ringan`/`Sedang`/`Bahaya`), judul, dan deskripsi.
  - Mengambil koordinat GPS otomatis via `LocationRepository` tanpa mengunci *bounding box* Bali agar mudah dites di emulator.
  - Validasi form standar berjalan; saat online mengirim foto ke `report-images` dan data ke `reports`, saat offline atau memilih *Simpan Draft* menyimpan ke SQLite (`offline_drafts`).

### T04 — Login Pengguna (`LoginScreen`)
- **Penanggung Jawab:** Mirna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth/login_screen.dart`
- **Acceptance Criteria:**
  - Form memvalidasi email valid dan password minimal 6 karakter sebelum memanggil `AuthProvider.login()`.
  - Menampilkan state `loading` saat proses autentikasi dan pesan `error` yang jelas bila kredensial salah atau jaringan bermasalah.
  - Login berhasil memuat profil/peran pengguna dan mengarahkan ke halaman utama aplikasi.

### T05 — Registrasi Akun & Peran Demo (`RegisterScreen`)
- **Penanggung Jawab:** Mirna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/screens/auth/register_screen.dart`
- **Acceptance Criteria:**
  - Form memvalidasi nama lengkap, email, password, konfirmasi password, dan pilihan peran (`Pelapor` / `Petugas`) untuk kebutuhan demo MVP tanpa verifikasi OTP.
  - `AuthRepository.register()` mendaftarkan akun di Supabase Auth serta menyisipkan data ke tabel `profiles`.
  - Menangani state loading dan error duplikasi email atau kegagalan jaringan dengan pesan ramah pengguna.

### T06 — Manajemen Profil & Logout (`ProfileScreen`)
- **Penanggung Jawab:** Mirna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/profile_repository.dart`, `lib/providers/profile_provider.dart`, `lib/screens/profile/profile_screen.dart`
- **Acceptance Criteria:**
  - Menampilkan nama lengkap, email, dan badge peran (`Pelapor`/`Petugas`) dari `ProfileProvider` dengan state `loading`, `empty`, dan `error`.
  - Mendukung pembaruan nama profil ke tabel `profiles` melalui `ProfileRepository` dengan validasi form tidak boleh kosong.
  - Menyediakan tombol logout yang membersihkan sesi Supabase dan kembali ke `LoginScreen`, serta navigasi ke `AboutTeamScreen`.

### T07 — Beranda Feed Laporan (`HomeFeedScreen`)
- **Penanggung Jawab:** Trisna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/feed_provider.dart`, `lib/screens/feed/home_feed_screen.dart`, `lib/widgets/report_card.dart`
- **Acceptance Criteria:**
  - Mengambil daftar laporan terbaru dari tabel `reports` secara terurut waktu terbaru melalui `FeedProvider`.
  - Menampilkan thumbnail foto, judul, badge kategori, badge keparahan, dan badge status pada setiap item, serta mendukung pull-to-refresh.
  - Menangani state `loading`, `empty` (belum ada laporan), dan `error` dengan tombol coba lagi.

### T08 — Pencarian & Filter Laporan (`SearchFilterScreen`)
- **Penanggung Jawab:** Trisna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/feed_provider.dart`, `lib/screens/feed/search_filter_screen.dart`
- **Acceptance Criteria:**
  - Mendukung pencarian kata kunci judul/deskripsi serta filter kombinasi kategori (`road_damage`, `sidewalk_hazard`, `safety_facility`), keparahan, dan status.
  - Validasi input pencarian (trim whitespace) dan opsi reset filter berjalan mulus lewat `FeedProvider`.
  - Menampilkan state `loading`, `empty` (hasil tidak ditemukan), dan `error` dengan jelas.

### T09 — Riwayat Laporan Saya (`MyReportsScreen`)
- **Penanggung Jawab:** Trisna
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/feed_provider.dart`, `lib/screens/history/my_reports_screen.dart`
- **Acceptance Criteria:**
  - Mengambil daftar laporan khusus `user_id` pengguna yang sedang login dari `ReportRepository`.
  - Menampilkan status terkini tiap laporan (`Menunggu`/`Diproses`/`Selesai`) dan dapat diklik menuju `ReportDetailScreen`.
  - Menangani state `loading`, `empty` (arahan membuat laporan baru), dan `error`.

### T10 — Peta Radar OpenStreetMap (`MapRadarScreen`)
- **Penanggung Jawab:** Amel
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/map_provider.dart`, `lib/screens/map/map_radar_screen.dart`
- **Acceptance Criteria:**
  - Merender peta OpenStreetMap via `flutter_map` dan menampilkan marker seluruh laporan sesuai koordinat `latitude`/`longitude`.
  - Marker dibedakan secara visual berdasarkan status/keparahan dan menampilkan preview singkat atau navigasi ke `ReportDetailScreen` saat di-tap.
  - Menangani state `loading`, `empty` (peta tetap tampil dengan info belum ada pin), dan `error`.

### T11 — Daftar Laporan Sekitar GPS (`NearbyReportsScreen`)
- **Penanggung Jawab:** Amel
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/repositories/location_repository.dart`, `lib/providers/map_provider.dart`, `lib/screens/map/nearby_reports_screen.dart`
- **Acceptance Criteria:**
  - Mengambil koordinat GPS perangkat saat ini via `LocationRepository` dan menghitung jarak ke tiap laporan.
  - Mengurutkan daftar laporan dari jarak terdekat serta menampilkan estimasi jarak (meter/km) pada setiap kartu laporan.
  - Menangani izin lokasi ditolak/GPS mati pada state `error` dengan panduan aktivasi, serta state `loading` dan `empty`.

### T12 — Ringkasan Statistik Area (`AreaSummaryScreen`)
- **Penanggung Jawab:** Amel
- **Status:** `[ ]`
- **File/Folder Utama:** `lib/models/area_summary.dart`, `lib/repositories/report_repository.dart`, `lib/providers/map_provider.dart`, `lib/screens/map/area_summary_screen.dart`
- **Acceptance Criteria:**
  - Menampilkan agregasi jumlah total laporan berdasarkan 3 kategori terkunci, 3 tingkat keparahan, dan 3 status penyelesaian.
  - Mendukung pembaruan data (*refresh*) melalui `MapProvider` tanpa memanggil Supabase langsung dari Widget.
  - Menangani state `loading`, `empty`, dan `error` dengan komponen UI konsisten.

### T13 — Detail Laporan & Bukti Perbaikan (`ReportDetailScreen`)
- **Penanggung Jawab:** Wila
- **Status:** `[x]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/report_detail_provider.dart`, `lib/screens/detail/report_detail_screen.dart`
- **Acceptance Criteria:**
  - Menampilkan foto masalah, judul, deskripsi, kategori, keparahan, koordinat GPS, status terkini, dan riwayat catatan dari `report_followups`.
  - Jika status laporan `Selesai`, wajib menampilkan `proof_image_url` (foto bukti perbaikan) di bagian tindak lanjut.
  - Tombol aksi ke `PetugasFollowUpScreen` hanya muncul apabila pengguna login memiliki peran `Petugas`; state `loading`, `empty`, dan `error` ditangani lengkap.

### T14 — Tindak Lanjut Petugas (`PetugasFollowUpScreen`)
- **Penanggung Jawab:** Wila
- **Status:** `[x]`
- **File/Folder Utama:** `lib/repositories/report_repository.dart`, `lib/providers/followup_provider.dart`, `lib/screens/detail/petugas_followup_screen.dart`
- **Acceptance Criteria:**
  - Hanya dapat digunakan oleh peran `Petugas` untuk memperbarui status (`Menunggu` → `Diproses` → `Selesai`) dan mengisi catatan tindak lanjut (wajib min. karakter).
  - Validasi form **wajib menolak** penyimpanan ke status `Selesai` apabila foto bukti perbaikan belum dipilih.
  - Foto bukti dikompresi, diunggah ke `report-images/proofs/`, lalu menyisipkan record ke `report_followups` dan memperbarui `reports` secara konsisten.

### T15 — Manajemen & Sinkronisasi Draft Offline SQLite (`OfflineDraftScreen`)
- **Penanggung Jawab:** Wila
- **Status:** `[x]`
- **File/Folder Utama:** `lib/repositories/offline_draft_repository.dart`, `lib/providers/offline_draft_provider.dart`, `lib/screens/history/offline_draft_screen.dart`
- **Acceptance Criteria:**
  - Membaca dan menampilkan daftar draft dari tabel SQLite `offline_drafts` (thumbnail lokal, judul, kategori, keparahan, koordinat, dan status sinkronisasi).
  - Menyediakan tombol hapus draft serta tombol manual **Kirim/Sinkronkan** per item atau seluruh draft.
  - Saat sinkronisasi sukses (upload foto ke `report-images` + insert `reports`), draft dihapus dari SQLite; jika gagal karena masih offline, status menjadi `failed` dengan pesan error jelas tanpa menghapus data lokal; menangani state `loading`, `empty`, dan `error`.
