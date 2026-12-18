# CekJalan — Aplikasi Pelaporan & Audit Keselamatan Infrastruktur Jalan (Bali)

**CekJalan** adalah aplikasi mobile berbasis Flutter untuk pelaporan kerusakan jalan, hambatan trotoar, dan fasilitas keselamatan jalan di lingkup wilayah Bali. Aplikasi ini menggabungkan pemindaian berbasis **Gemini Vision API**, koordinat **GPS + OpenStreetMap**, serta penyimpanan draft offline **SQLite** agar pelaporan tetap berjalan meski di area minim sinyal.

---

## Fitur Utama

- **Scan AI Computer Vision + Koreksi Manual:** Klasifikasi otomatis ke 3 kategori (`road_damage`, `sidewalk_hazard`, `safety_facility`), saran keparahan (`Ringan`, `Sedang`, `Bahaya`), dan ringkasan singkat melalui Supabase Edge Function, lengkap dengan opsi koreksi manual dan fallback jika offline.
- **Pelaporan Offline (SQLite):** Menyimpan draft laporan lengkap (foto lokal, koordinat GPS, dan isian form) di `sqflite` lalu menyinkronkan secara manual saat koneksi tersedia.
- **Peta Radar & Analisis Spasial:** Visualisasi pin laporan pada peta OpenStreetMap (`flutter_map`), daftar laporan terdekat berbasis GPS, serta ringkasan statistik area.
- **Tindak Lanjut Closed-Loop Pelapor & Petugas:** Pelacakan siklus status `Menunggu` → `Diproses` → `Selesai` dengan kewajiban unggah foto bukti perbaikan oleh Petugas.

---

## Tech Stack & Arsitektur

- **Frontend Mobile:** Flutter (Dart) — Arsitektur **Screen – Provider – Repository** (`provider`)
- **Backend as a Service:** Supabase (Auth, PostgreSQL + Row Level Security, Storage, Edge Functions)
- **Offline Storage:** SQLite (`sqflite`, `path`)
- **Peta & Lokasi:** `flutter_map`, `latlong2`, `geolocator`
- **Media & Utilitas:** `image_picker`, `flutter_image_compress`, `flutter_dotenv`
- **Computer Vision:** Gemini Vision API (melalui Supabase Edge Function `analyze-road`)

### Struktur Folder Utama

```text
├── AGENTS.md                  # Aturan kerja agen AI, konvensi kode, & aturan ai-log
├── docs/
│   ├── input/ide.md           # Kesepakatan ide awal & batasan lingkup Bali
│   ├── PRD.md                 # Product Requirements Document
│   ├── ARCHITECTURE.md        # Rancangan arsitektur & skema database
│   ├── TASKS.md               # Pembagian task tim (T01 - T15)
│   └── ai-log/                # Catatan riwayat penggunaan AI tiap anggota (<NIM>_<Nama>.md)
├── lib/
│   ├── core/                  # Konfigurasi Supabase, AppColors, & AppTheme
│   ├── models/                # Model data (User, Report, VisionResult)
│   ├── repositories/          # Akses data Supabase, SQLite, GPS, & Vision API
│   ├── providers/             # State management (ChangeNotifier)
│   ├── screens/               # 15 halaman aktif (auth, profile, report, feed, map, detail, history)
│   └── widgets/               # Komponen UI reusable (AppStateWidget, StatusBadge, PrimaryButton)
└── supabase/
    ├── schema.sql             # Query pembuatan tabel, Storage bucket, & aturan RLS
    └── functions/analyze-road/# Edge Function untuk memanggil Gemini Vision API
```

### Cara Setup & Menjalankan

1. **Siapkan konfigurasi `.env` dari template:**
   - Windows (PowerShell):
     ```powershell
     Copy-Item .env.example .env
     ```
   - macOS / Linux:
     ```bash
     cp .env.example .env
     ```
   Lalu isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` milik proyek Supabase CekJalan pada file `.env` (jangan pernah commit `.env` ke Git).
2. **Pasang dependensi Flutter:**
   ```bash
   flutter pub get
   ```
3. **Siapkan backend Supabase:**
   - Jalankan query pada `supabase/schema.sql` di SQL Editor Supabase.
   - Deploy Edge Function `supabase/functions/analyze-road` dan atur secret `GEMINI_API_KEY` melalui Supabase CLI (`supabase secrets set GEMINI_API_KEY=...`).
4. **Jalankan aplikasi:**
   ```bash
   flutter run
   ```

### Tim Pengembang

| Nama | NIM | Peran & Modul |
| :--- | :--- | :--- |
| Tandika | 2415051080 | Ketua — Setup Proyek, Edge Function CV, `CvScanScreen`, `CreateReportFormScreen`, `AboutTeamScreen` |
| Mirna | 2415051018 | Auth & Profil — `LoginScreen`, `RegisterScreen`, `ProfileScreen` |
| Trisna | 2415051072 | Feed, Pencarian & Riwayat — `HomeFeedScreen`, `SearchFilterScreen`, `MyReportsScreen` |
| Amel | 2415051042 | Spasial, Peta GPS & Statistik — `MapRadarScreen`, `NearbyReportsScreen`, `AreaSummaryScreen` |
| Wila | 2415051088 | Detail, Tindak Lanjut & Draft Offline — `ReportDetailScreen`, `PetugasFollowUpScreen`, `OfflineDraftScreen` |
