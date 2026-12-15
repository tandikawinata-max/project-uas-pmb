# Dokumen Ide & Kesepakatan Final Tim — CekJalan

## 1. Identitas Aplikasi
- **Nama Aplikasi:** CekJalan
- **Fokus:** Pelaporan & Audit Keselamatan Infrastruktur Jalan Lingkup Bali
- **Target Platform:** Mobile (Flutter)
- **Arsitektur & Stack:**
  - Flutter dengan pola **Screen - Provider - Repository** (`provider`)
  - Backend: **Supabase** (Auth, PostgreSQL + RLS, Storage, Edge Function)
  - Offline Storage: **SQLite** (`sqflite`)
  - Spasial & Peta: **GPS** + **OpenStreetMap** (`flutter_map`)
  - Computer Vision: **Gemini Vision API** via Supabase Edge Function

## 2. Masalah Nyata yang Diselesaikan
Kerusakan jalan, trotoar, dan fasilitas keselamatan di Bali sering dilaporkan oleh masyarakat tanpa klasifikasi tingkat bahaya yang jelas, tanpa koordinat GPS yang presisi, tidak dapat dicatat ketika pengguna berada di area minim sinyal (offline), serta tidak memiliki transparansi status tindak lanjut dan bukti perbaikan.

## 3. Ruang Lingkup Domain & Aturan Bisnis Terkunci

### A. 3 Kategori Masalah Terkunci
1. `road_damage` — **Jalan Rusak**: lubang aspal, beton pecah, bahu jalan amblas.
2. `sidewalk_hazard` — **Trotoar & Pejalan Kaki**: trotoar pecah, guiding block tertutup parkir/lapak, kabel menjuntai rendah.
3. `safety_facility` — **Fasilitas Keselamatan**: PJU mati/roboh, cermin tikungan pecah, lampu rambu/APILL mati.

> **Aturan Computer Vision:** Setelah proses scan CV menggunakan Gemini Vision API, sistem **wajib menyediakan opsi koreksi manual kategori** oleh pengguna sebelum laporan dikirim.

### B. Tingkat Keparahan (Severity)
1. **Ringan**
2. **Sedang**
3. **Bahaya**

### C. Siklus Status Laporan
`Menunggu` -> `Diproses` -> `Selesai`
- Perubahan status ke **`Selesai`** **wajib disertai foto bukti perbaikan** yang diunggah oleh Petugas.

### D. Peran Pengguna (User Roles)
1. **`Pelapor`**: Masyarakat/pengguna umum yang memindai masalah, membuat laporan (online maupun draft offline SQLite), memantau feed, peta, dan riwayat laporan sendiri.
2. **`Petugas`**: Pihak penindak lanjut yang memproses laporan masuk, memperbarui status (`Menunggu` -> `Diproses` -> `Selesai`), dan mengunggah foto bukti perbaikan.

> **Catatan Scope MVP Demo:** Untuk tahap MVP demo UAS, alur kerja menggunakan **simulasi closed-loop di Supabase**. Fitur *auto-routing* ke instansi nyata (PUPR, Dishub, Satpol PP) dicatat sebagai **Future Development**.

## 4. Daftar 15 Screen Fungsional Aktif
Total screen aktif adalah **15 Screen Fungsional** (di luar Splash Screen), rata **3 screen per anggota**. Seluruh screen wajib memiliki validasi form (jika menerima input) serta menangani state **`loading`**, **`empty`**, dan **`error`**.

1. `LoginScreen`
2. `RegisterScreen`
3. `ProfileScreen`
4. `CvScanScreen`
5. `CreateReportFormScreen`
6. `AboutTeamScreen`
7. `HomeFeedScreen`
8. `SearchFilterScreen`
9. `MyReportsScreen`
10. `MapRadarScreen`
11. `NearbyReportsScreen`
12. `AreaSummaryScreen`
13. `ReportDetailScreen`
14. `PetugasFollowUpScreen`
15. `OfflineDraftScreen`

## 5. Pembagian Tugas Tim (5 Orang — 3 Screen per Anggota)

| Anggota | Peran / Fokus Modul | Tanggung Jawab Utama & Screen (3 Screen/Anggota) |
| :--- | :--- | :--- |
| **Mirna** | Auth & Profil | Autentikasi dan manajemen profil pengguna (`LoginScreen`, `RegisterScreen`, `ProfileScreen`) |
| **Tandika (Ketua)** | Setup Proyek, AI CV Edge Function, Kamera, Pelaporan & Info Tim | Setup fondasi proyek, Supabase Edge Function untuk Gemini Vision API, pemindaian kamera, pembuatan laporan, dan informasi tim (`CvScanScreen`, `CreateReportFormScreen`, `AboutTeamScreen`) |
| **Trisna** | Feed, Pencarian & Riwayat | Beranda feed laporan, pencarian/filter kategori & keparahan, serta riwayat laporan pengguna (`HomeFeedScreen`, `SearchFilterScreen`, `MyReportsScreen`) |
| **Amel** | Spasial, Peta GPS & Ringkasan | Peta interaktif OpenStreetMap, deteksi laporan sekitar berbasis GPS, dan ringkasan kondisi area (`MapRadarScreen`, `NearbyReportsScreen`, `AreaSummaryScreen`) |
| **Wila** | Detail, Tindak Lanjut Petugas & Draft Offline SQLite | Tampilan detail laporan, alur tindak lanjut petugas + unggah foto bukti perbaikan, serta penyimpanan & sinkronisasi draft offline SQLite (`ReportDetailScreen`, `PetugasFollowUpScreen`, `OfflineDraftScreen`) |
