# Arsitektur Sistem — CekJalan

Dokumen ini menetapkan struktur folder, kontrak arsitektur **Screen – Provider – Repository**, skema database **Supabase (PostgreSQL + RLS)**, skema penyimpanan lokal **SQLite**, serta daftar package resmi proyek **CekJalan**.

---

## 1. Daftar Package Resmi (Gratis / Tanpa Billing)
Seluruh dependensi di `pubspec.yaml` menggunakan package berikut:
- `supabase_flutter` — Auth, PostgREST, Storage, Edge Function client
- `provider` — State management (`ChangeNotifier`)
- `sqflite` — Database lokal SQLite untuk draft offline
- `path` — Resolusi path file database SQLite
- `geolocator` — Pengambilan koordinat GPS & perhitungan jarak spasial
- `flutter_map` — Peta interaktif OpenStreetMap
- `latlong2` — Tipe koordinat `LatLng` untuk `flutter_map`
- `image_picker` — Pengambilan foto dari kamera/galeri
- `flutter_image_compress` — Kompresi foto sisi klien sebelum upload/scan CV
- `flutter_dotenv` — Pembacaan konfigurasi `.env`

---

## 2. Struktur Folder Proyek
```text
project_uas/
├── .env                              # Konfigurasi lokal (diabaikan .gitignore)
├── .env.example                      # Template variabel environment tanpa rahasia
├── .gitignore                        # Wajib memuat .env
├── AGENTS.md
├── README.md
├── docs/
│   ├── PRD.md
│   ├── ARCHITECTURE.md
│   ├── TASKS.md
│   ├── input/ide.md
│   └── ai-log/
├── supabase/
│   ├── schema.sql                    # Definisi tabel, RLS policies, & bucket
│   └── functions/
│       └── analyze-road/
│           └── index.ts              # Edge Function pemanggil Gemini Vision API
└── lib/
    ├── main.dart
    ├── app.dart                      # MultiProvider & routing aplikasi
    ├── core/
    │   ├── app_colors.dart           # Palet warna terpusat & semantik severity/status
    │   ├── app_theme.dart            # Material 3 ThemeData (AppTheme.lightTheme)
    │   ├── config/
    │   │   └── env_config.dart       # Akses aman variabel .env via flutter_dotenv
    │   ├── constants/
    │   │   └── app_constants.dart    # 3 kategori terkunci, severity, status, bucket
    │   └── utils/
    │       ├── image_compressor.dart # Helper kompresi foto (< 1 MB)
    │       └── validators.dart       # Validasi form standar UI
    ├── models/
    │   ├── user_profile.dart
    │   ├── report.dart
    │   ├── report_followup.dart
    │   ├── offline_draft.dart
    │   ├── cv_analysis_result.dart
    │   └── area_summary.dart
    ├── repositories/
    │   ├── auth_repository.dart
    │   ├── profile_repository.dart
    │   ├── road_vision_repository.dart
    │   ├── report_repository.dart
    │   ├── offline_draft_repository.dart
    │   └── location_repository.dart
    ├── providers/
    │   ├── auth_provider.dart
    │   ├── profile_provider.dart
    │   ├── cv_scan_provider.dart
    │   ├── report_form_provider.dart
    │   ├── feed_provider.dart
    │   ├── map_provider.dart
    │   ├── report_detail_provider.dart
    │   ├── followup_provider.dart
    │   └── offline_draft_provider.dart
    ├── screens/
    │   ├── auth/
    │   │   ├── login_screen.dart
    │   │   └── register_screen.dart
    │   ├── profile/
    │   │   ├── profile_screen.dart
    │   │   └── about_team_screen.dart
    │   ├── report/
    │   │   ├── cv_scan_screen.dart
    │   │   └── create_report_form_screen.dart
    │   ├── feed/
    │   │   ├── home_feed_screen.dart
    │   │   └── search_filter_screen.dart
    │   ├── map/
    │   │   ├── map_radar_screen.dart
    │   │   ├── nearby_reports_screen.dart
    │   │   └── area_summary_screen.dart
    │   ├── detail/
    │   │   ├── report_detail_screen.dart
    │   │   └── petugas_followup_screen.dart
    │   └── history/
    │       ├── my_reports_screen.dart
    │       └── offline_draft_screen.dart
    └── widgets/
        ├── app_state_widget.dart     # AppLoadingView, AppEmptyView, AppErrorView
        ├── primary_button.dart       # Tombol utama dengan state isLoading
        ├── report_card.dart
        └── status_badge.dart         # Badge warna otomatis status & severity
```

---

## 3. Kontrak Kelas Arsitektur (Screen – Provider – Repository)

Aturan ketergantungan searah: **Screen → Provider → Repository → Sumber Data (Supabase / SQLite / GPS)**.

1. **Screen (`lib/screens/**`):**
   - Mengonsumsi state via `context.watch<T>()` / `context.read<T>()` (`Provider`).
   - Wajib merender state `loading`, `empty`, `error`, dan `data`, serta melakukan validasi input form tingkat UI.
   - **Dilarang** mengimpor `supabase_flutter` atau `sqflite` secara langsung.
2. **Provider (`lib/providers/**`):**
   - Turunan `ChangeNotifier` dengan properti standar `isLoading`, `errorMessage`, dan data domain.
   - Mengatur transisi state UI, memanggil satu atau lebih `Repository`, dan menangkap exception untuk diubah menjadi pesan ramah pengguna.
3. **Repository (`lib/repositories/**`):**
   - Membungkus akses Supabase (`PostgREST`, `Auth`, `Storage`, `Functions`), SQLite (`sqflite`), dan `geolocator`.

### Abstraksi `RoadVisionRepository`
```dart
// lib/repositories/road_vision_repository.dart
abstract class RoadVisionRepository {
  /// Mengirim foto terkompresi ke backend CV untuk mendapat saran kategori,
  /// tingkat keparahan, dan ringkasan masalah.
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile);
}

class SupabaseRoadVisionRepository implements RoadVisionRepository {
  final SupabaseClient _client;
  SupabaseRoadVisionRepository(this._client);

  @override
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile) async {
    // 1. Encode image bytes ke base64
    // 2. Invoke Supabase Edge Function 'analyze-road'
    // 3. Parse JSON -> CvAnalysisResult(category, severity, summary)
    // 4. Lempar exception terstruktur bila timeout/gagal/offline
  }
}
```
> **Catatan Desain:** Abstraksi `RoadVisionRepository` memungkinkan penggantian implementasi di masa depan (misal ke `.tflite` on-device) tanpa mengubah `CvScanProvider` maupun `CvScanScreen`.

---

## 4. Skema Database Supabase (PostgreSQL) & Storage

### 4.1 Bucket Storage
- **Nama Bucket:** `report-images` (publik/signed URL sesuai konfigurasi baca untuk aplikasi).
  - Path foto laporan awal: `issues/{user_id}/{timestamp}.jpg`
  - Path foto bukti perbaikan: `proofs/{report_id}/{timestamp}.jpg`

### 4.2 Skema Tabel PostgreSQL
1. **`profiles`**
   - `id` `uuid` PK (`REFERENCES auth.users(id) ON DELETE CASCADE`)
   - `full_name` `text` NOT NULL
   - `email` `text` NOT NULL
   - `role` `text` NOT NULL CHECK (`role IN ('Pelapor', 'Petugas')`) DEFAULT `'Pelapor'`
   - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
   - `updated_at` `timestamptz` NOT NULL DEFAULT `now()`

2. **`reports`**
   - `id` `uuid` PK DEFAULT `gen_random_uuid()`
   - `user_id` `uuid` NOT NULL (`REFERENCES public.profiles(id) ON DELETE CASCADE`)
   - `title` `text` NOT NULL
   - `description` `text` NOT NULL
   - `category` `text` NOT NULL CHECK (`category IN ('road_damage', 'sidewalk_hazard', 'safety_facility')`)
   - `severity` `text` NOT NULL CHECK (`severity IN ('Ringan', 'Sedang', 'Bahaya')`)
   - `status` `text` NOT NULL CHECK (`status IN ('Menunggu', 'Diproses', 'Selesai')`) DEFAULT `'Menunggu'`
   - `image_url` `text` NOT NULL
   - `proof_image_url` `text` NULL
   - `latitude` `double precision` NOT NULL
   - `longitude` `double precision` NOT NULL
   - `address_label` `text` NULL
   - `cv_suggested_category` `text` NULL
   - `is_cv_corrected` `boolean` NOT NULL DEFAULT `false`
   - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
   - `updated_at` `timestamptz` NOT NULL DEFAULT `now()`

3. **`report_followups`**
   - `id` `uuid` PK DEFAULT `gen_random_uuid()`
   - `report_id` `uuid` NOT NULL (`REFERENCES public.reports(id) ON DELETE CASCADE`)
   - `petugas_id` `uuid` NOT NULL (`REFERENCES public.profiles(id) ON DELETE CASCADE`)
   - `previous_status` `text` NOT NULL CHECK (`previous_status IN ('Menunggu', 'Diproses', 'Selesai')`)
   - `new_status` `text` NOT NULL CHECK (`new_status IN ('Menunggu', 'Diproses', 'Selesai')`)
   - `note` `text` NOT NULL
   - `proof_image_url` `text` NULL
   - `created_at` `timestamptz` NOT NULL DEFAULT `now()`

### 4.3 Aturan Row Level Security (RLS)
Semua tabel wajib mengaktifkan `ALTER TABLE ... ENABLE ROW LEVEL SECURITY;`.

| Tabel | Operasi | Aturan Peran `Pelapor` & `Petugas` |
| :--- | :--- | :--- |
| `profiles` | `SELECT` | Semua pengguna terautentikasi dapat membaca profil dasar (`auth.role() = 'authenticated'`). |
| `profiles` | `INSERT` / `UPDATE` | Hanya pemilik akun (`auth.uid() = id`). |
| `reports` | `SELECT` | Semua pengguna terautentikasi (`Pelapor` & `Petugas`) dapat membaca laporan untuk feed, peta, dan detail. |
| `reports` | `INSERT` | Pengguna terautentikasi hanya boleh membuat laporan atas namanya sendiri (`auth.uid() = user_id`). |
| `reports` | `UPDATE` | Hanya akun dengan `role = 'Petugas'` pada tabel `profiles` yang boleh memperbarui `status`, `proof_image_url`, dan `updated_at`. |
| `report_followups` | `SELECT` | Semua pengguna terautentikasi dapat membaca riwayat tindak lanjut laporan. |
| `report_followups` | `INSERT` | Hanya akun dengan `role = 'Petugas'` (`auth.uid() = petugas_id` dan `profiles.role = 'Petugas'`). |
| `storage.objects` (`report-images`) | `SELECT` / `INSERT` | Pengguna terautentikasi dapat membaca objek di bucket `report-images` dan mengunggah foto sesuai folder (`issues/` untuk pelapor/petugas, `proofs/` untuk petugas). |

---

## 5. Skema Database Lokal SQLite (`offline_drafts`)
Digunakan oleh `OfflineDraftRepository` via `sqflite` untuk menyimpan laporan ketika jaringan terputus atau pengguna memilih simpan draft:

```sql
CREATE TABLE offline_drafts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  local_image_path TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  category TEXT NOT NULL,
  severity TEXT NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  address_label TEXT,
  cv_suggested_category TEXT,
  is_cv_corrected INTEGER NOT NULL DEFAULT 0,
  sync_status TEXT NOT NULL DEFAULT 'pending',
  error_message TEXT,
  created_at TEXT NOT NULL
);
```
- `sync_status`: `'pending'` atau `'failed'`.
- Saat tombol **Kirim/Sinkronkan** di `OfflineDraftScreen` berhasil mengunggah `local_image_path` ke bucket `report-images` dan menyisipkan baris ke tabel `reports`, record di `offline_drafts` dihapus dari SQLite.
