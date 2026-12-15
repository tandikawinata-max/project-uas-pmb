# Product Requirements Document (PRD) — CekJalan

## 1. Product Overview
**CekJalan** adalah aplikasi mobile pelaporan dan audit keselamatan infrastruktur jalan lingkup **Bali** berbasis Flutter dengan arsitektur **Screen – Provider – Repository**. Aplikasi ini memungkinkan masyarakat (`Pelapor`) memindai kerusakan jalan menggunakan kamera dan **Gemini Vision API** (melalui Supabase Edge Function), melengkapi koordinat GPS secara otomatis, menyimpan draft saat offline di **SQLite (`sqflite`)**, serta memantau status perbaikan secara transparan bersama `Petugas`.

Untuk target **MVP 4 hari UAS**, seluruh alur backend menggunakan simulasi *closed-loop* di **Supabase** (Auth email + password tanpa verifikasi OTP, PostgreSQL + RLS, Storage, dan Edge Function) serta peta **OpenStreetMap (`flutter_map`)**.

---

## 2. Masalah & Batasan Lingkup Bali

### 2.1 Masalah Nyata
Pelaporan kerusakan jalan, trotoar, dan fasilitas keselamatan di Bali selama ini sering dilakukan tanpa klasifikasi tingkat bahaya, tanpa koordinat GPS presisi, gagal dicatat saat pelapor berada di area minim sinyal (offline), serta minim transparansi status dan bukti perbaikan.

### 2.2 Aturan Domain Terkunci
1. **3 Kategori Masalah:**
   - `road_damage` (**Jalan Rusak**): lubang aspal, beton pecah, bahu jalan amblas.
   - `sidewalk_hazard` (**Trotoar & Pejalan Kaki**): trotoar pecah, *guiding block* tertutup parkir/lapak, kabel menjuntai rendah.
   - `safety_facility` (**Fasilitas Keselamatan**): PJU mati/roboh, cermin tikungan pecah, lampu rambu/APILL mati.
2. **Tingkat Keparahan:** `Ringan`, `Sedang`, `Bahaya`.
3. **Siklus Status:** `Menunggu` → `Diproses` → `Selesai` (transisi ke `Selesai` **wajib** menyertakan foto bukti perbaikan).

### 2.3 Batasan MVP 4 Hari
- **Auth Cepat Demo:** Email + password tanpa verifikasi OTP; pengguna dapat memilih peran saat registrasi atau memakai akun `Petugas` yang di-seed via SQL.
- **Fallback CV:** Edge Function Gemini Vision mengembalikan kategori, saran keparahan, dan ringkasan singkat; ketiganya **wajib bisa dikoreksi manual**. Jika CV gagal, timeout, atau offline, user tetap diarahkan ke form pelaporan manual.
- **Offline SQLite:** Draft menyimpan path foto lokal, koordinat GPS, dan isian form saat offline atau saat menekan *Simpan Draft*; sinkronisasi dilakukan lewat tombol manual **Kirim/Sinkronkan**.
- **Validasi GPS Emulator-Friendly:** Validasi form standar (judul/deskripsi min. karakter, foto dan kategori wajib) tanpa mengunci koordinat ke *bounding box* Bali agar mudah diuji di emulator.

---

## 3. Peran Pengguna (User Roles)
1. **`Pelapor`:** Memindai objek via CV atau input manual, mengirim laporan online, menyimpan & menyinkronkan draft offline, memantau feed, mencari/filter laporan, melihat peta radar & area sekitar, serta memantau riwayat laporan miliknya.
2. **`Petugas`:** Mengakses feed, peta, dan detail seluruh laporan, lalu memproses tindak lanjut (`Menunggu` → `Diproses` → `Selesai`) beserta catatan tindak lanjut dan foto bukti perbaikan.

---

## 4. User Stories & Acceptance Criteria

| ID | Peran | User Story | Acceptance Criteria |
| :--- | :--- | :--- | :--- |
| **US-01** | Pelapor / Petugas | Sebagai pengguna, saya ingin mendaftar dan login dengan email & password (tanpa OTP) agar cepat masuk sesuai peran. | Form memvalidasi format email, panjang password min. 6 karakter, dan peran (`Pelapor`/`Petugas`); login berhasil mengarahkan ke beranda sesuai sesi Supabase Auth; error kredensial tampil jelas. |
| **US-02** | Pelapor / Petugas | Sebagai pengguna, saya ingin melihat dan memperbarui profil serta mengetahui info tim pengembang. | `ProfileScreen` menampilkan nama, email, peran, dan aksi logout; `AboutTeamScreen` menampilkan profil 5 anggota tim dan ringkasan aplikasi CekJalan. |
| **US-03** | Pelapor | Sebagai pelapor, saya ingin memfoto masalah infrastruktur agar AI menyarankan kategori, keparahan, dan deskripsi awal. | `CvScanScreen` mengambil foto kamera/galeri, memanggil Edge Function Gemini Vision, lalu meneruskan saran kategori, keparahan, dan ringkasan ke form; jika gagal/offline, muncul pesan informasi dan user tetap bisa lanjut ke form manual. |
| **US-04** | Pelapor | Sebagai pelapor, saya ingin mengoreksi hasil AI, mengambil koordinat GPS, dan mengirim laporan atau menyimpannya sebagai draft offline. | `CreateReportFormScreen` menyediakan dropdown koreksi kategori (3 kategori terkunci) & keparahan, auto-ambil GPS, validasi judul/deskripsi min. karakter serta foto & kategori wajib; saat offline/memilih simpan draft, data tersimpan ke SQLite. |
| **US-05** | Pelapor / Petugas | Sebagai pengguna, saya ingin melihat feed laporan terbaru, mencari, dan memfilter laporan agar cepat menemukan isu prioritas. | `HomeFeedScreen` menampilkan daftar laporan dengan state loading/empty/error; `SearchFilterScreen` memfilter berdasarkan kata kunci, kategori, keparahan, dan status; `MyReportsScreen` menampilkan laporan milik user aktif. |
| **US-06** | Pelapor / Petugas | Sebagai pengguna, saya ingin memantau sebaran laporan pada peta, daftar sekitar GPS, dan ringkasan area. | `MapRadarScreen` merender pin OpenStreetMap (`flutter_map`) sesuai koordinat laporan; `NearbyReportsScreen` mengurutkan/memfilter laporan terdekat dari GPS perangkat; `AreaSummaryScreen` menampilkan agregasi jumlah laporan per kategori, keparahan, dan status. |
| **US-07** | Pelapor / Petugas | Sebagai pengguna, saya ingin melihat detail lengkap laporan beserta foto awal, peta lokasi, dan foto bukti perbaikan jika sudah selesai. | `ReportDetailScreen` menampilkan foto masalah, kategori, keparahan, koordinat, status terkini, catatan petugas, dan foto bukti perbaikan (bila status `Selesai`). |
| **US-08** | Petugas | Sebagai petugas, saya ingin memperbarui status laporan dan mengunggah foto bukti perbaikan saat menutup laporan. | `PetugasFollowUpScreen` hanya dapat diakses peran `Petugas`, mendukung ubah status `Menunggu` → `Diproses` → `Selesai`; penyimpanan status `Selesai` ditolak validasi form bila foto bukti perbaikan belum dilampirkan. |
| **US-09** | Pelapor | Sebagai pelapor, saya ingin mengelola draft offline SQLite dan mengirimkannya saat sinyal kembali tersedia. | `OfflineDraftScreen` menampilkan daftar draft lokal (foto path, GPS, kategori, waktu), mendukung hapus draft dan tombol manual **Kirim/Sinkronkan** yang mengunggah foto ke Storage lalu insert ke PostgreSQL dan menghapus draft lokal setelah sukses. |

---

## 5. Daftar 15 Screen Fungsional Aktif & Pembagian Tim
Total **15 Screen Fungsional Aktif** (di luar Splash Screen), rata **3 screen per anggota**:

| Anggota | Screen | Tanggung Jawab Fungsional Utama |
| :--- | :--- | :--- |
| **Mirna** | `LoginScreen` | Autentikasi email + password, validasi form, navigasi ke Register & Beranda. |
| **Mirna** | `RegisterScreen` | Registrasi akun baru, pilihan peran demo (`Pelapor`/`Petugas`), validasi input. |
| **Mirna** | `ProfileScreen` | Tampil data akun/peran, edit nama profil, tombol logout, akses `AboutTeamScreen`. |
| **Tandika** | `CvScanScreen` | Tangkap foto, panggil Edge Function Gemini Vision, fallback manual saat gagal/offline. |
| **Tandika** | `CreateReportFormScreen` | Koreksi manual kategori/keparahan/ringkasan, ambil GPS, kirim online atau simpan draft SQLite. |
| **Tandika** | `AboutTeamScreen` | Informasi aplikasi CekJalan lingkup Bali dan daftar tim pengembang. |
| **Trisna** | `HomeFeedScreen` | Daftar laporan terbaru dari Supabase, badge kategori/keparahan/status, pull-to-refresh. |
| **Trisna** | `SearchFilterScreen` | Pencarian teks serta filter kategori, tingkat keparahan, dan status laporan. |
| **Trisna** | `MyReportsScreen` | Daftar riwayat laporan yang dibuat oleh akun yang sedang login. |
| **Amel** | `MapRadarScreen` | Peta OpenStreetMap (`flutter_map`) dengan marker warna status/keparahan & tap ke detail. |
| **Amel** | `NearbyReportsScreen` | Daftar laporan terdekat berdasarkan koordinat GPS perangkat dan estimasi jarak. |
| **Amel** | `AreaSummaryScreen` | Ringkasan statistik laporan berdasarkan kategori, keparahan, dan status penyelesaian. |
| **Wila** | `ReportDetailScreen` | Rincian laporan, foto awal, lokasi, riwayat status, foto bukti perbaikan, dan tombol tindak lanjut (khusus `Petugas`). |
| **Wila** | `PetugasFollowUpScreen` | Form pembaruan status (`Diproses`/`Selesai`), catatan petugas, dan upload wajib foto bukti perbaikan. |
| **Wila** | `OfflineDraftScreen` | Daftar draft SQLite lokal, hapus draft, dan tombol manual **Kirim/Sinkronkan** ke Supabase. |

---

## 6. Non-Functional Requirements (NFR)
1. **Arsitektur & State UI:** Seluruh kode Flutter wajib mematuhi pemisahan **Screen – Provider (`ChangeNotifier`) – Repository**. Setiap dari 15 screen wajib menangani state `loading`, `empty`, dan `error`, serta validasi form di layer UI/Provider.
2. **Kompresi Foto & Performa:** Foto laporan dan foto bukti perbaikan wajib dikompresi di sisi klien sebelum dikirim ke Edge Function CV atau diunggah ke Supabase Storage (target ukuran ringkas < 1 MB / resolusi terukur) agar hemat kuota dan responsif di jaringan mobile.
3. **Keamanan & Privasi:**
   - Variabel sensitif klien (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) disimpan di `.env` dan wajib masuk `.gitignore`.
   - **Gemini Vision API Key** wajib disimpan di **Supabase Edge Function Secrets**, dilarang keras di-hardcode pada `lib/` atau dokumen/log.
   - Tabel PostgreSQL Supabase wajib mengaktifkan **Row Level Security (RLS)** sesuai peran `Pelapor` dan `Petugas`.
4. **Reliabilitas Offline:** Kegagalan jaringan saat pelaporan tidak boleh menghilangkan data pengguna; draft lokal `sqflite` tetap bertahan hingga berhasil disinkronkan atau dihapus manual oleh pengguna.

---

## 7. Future Development
1. **Auto-Routing Multi-Instansi Nyata:** Pengarahan otomatis laporan terverifikasi ke instansi berwenang di Bali berdasarkan kategori (`road_damage` → **PUPR**, `safety_facility` → **Dishub**, `sidewalk_hazard` → **Satpol PP** / instansi terkait) beserta webhook/notifikasi eksternal.
2. **Migrasi Model CV On-Device (`.tflite` / YOLO):** Dukungan inferensi Computer Vision langsung di perangkat menggunakan model ringan `.tflite` atau YOLO agar deteksi kategori tetap berjalan akurat meskipun pengguna berada dalam kondisi 100% offline.
