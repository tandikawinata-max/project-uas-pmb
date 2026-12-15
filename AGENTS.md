# AGENTS.md — Panduan Kerja Agen AI Proyek CekJalan

Dokumen ini menjadi aturan wajib bagi seluruh agen AI dan anggota tim pengembang **CekJalan** (Aplikasi Pelaporan & Audit Keselamatan Infrastruktur Jalan Lingkup Bali).

## 1. Ringkasan Stack Teknologi
- **Frontend Mobile:** Flutter (Dart)
- **State Management & Arsitektur:** `Provider` dengan pola **Screen - Provider - Repository**
- **Backend as a Service:** Supabase (Auth, PostgreSQL + Row Level Security / RLS, Storage, Edge Functions)
- **Database Lokal (Offline):** SQLite via `sqflite`
- **Peta & Lokasi:** GPS + OpenStreetMap (`flutter_map`)
- **Computer Vision:** Gemini Vision API (dipanggil melalui Supabase Edge Function, bukan langsung dari aplikasi Flutter)

## 2. Standar Arsitektur Flutter (Screen - Provider - Repository)
Seluruh implementasi kode Flutter di dalam `lib/` wajib mematuhi pemisahan tanggung jawab berikut:
1. **Screen (`presentation/` / `screens/`):**
   - Hanya bertanggung jawab atas UI, layout, navigasi, validasi input form tingkat UI, serta menampilkan state `loading`, `empty`, `error`, dan `success/data`.
   - **Dilarang** memanggil Supabase client, SQLite (`sqflite`), HTTP client, atau logika bisnis langsung dari dalam Widget/Screen.
2. **Provider (`providers/`):**
   - Menggunakan package `provider` (`ChangeNotifier`) sebagai satu-satunya state management resmi proyek.
   - Mengelola state UI (`isLoading`, `errorMessage`, data list/detail, filter, status sinkronisasi), validasi alur bisnis, serta memanggil **Repository**.
   - **Dilarang** menulis query SQL mentah atau memanggil API eksternal langsung tanpa melalui Repository.
3. **Repository (`repositories/`):**
   - Satu-satunya layer yang berkomunikasi dengan sumber data: Supabase (Auth, PostgREST, Storage, Edge Function), SQLite (`sqflite`), dan layanan GPS/sensor perangkat.
   - Mengembalikan model data yang terstruktur ke Provider dan membungkus error teknis menjadi pesan/exception yang jelas.

## 3. Aturan Keamanan
- **Dilarang keras melakukan hardcode** API key, secret key, anon key sensitif, URL kredensial privat, password, atau access token di dalam kode sumber (`lib/`, `supabase/functions/`, dokumen, maupun log).
- Konfigurasi sisi klien wajib menggunakan file `.env` dan **wajib dimasukkan ke `.gitignore`** agar tidak pernah ter-commit ke repositori.
- **Gemini Vision API Key** dan rahasia server lainnya **wajib** disimpan di **Supabase Edge Function Secrets** (`supabase secrets set ...`), dan seluruh pemanggilan Gemini Vision API wajib melewati Supabase Edge Function — tidak boleh dipanggil langsung dari aplikasi Flutter.
- Pastikan aturan **Row Level Security (RLS)** aktif pada seluruh tabel PostgreSQL Supabase sesuai peran (`Pelapor` dan `Petugas`).

## 4. Aturan Git & Kolaborasi Tim
- **Wajib menjalankan `git pull origin main` sebelum mulai bekerja** atau sebelum membuat branch fitur baru agar kode selalu sinkron dengan versi terbaru.
- **Dilarang mengedit atau melakukan push langsung ke branch `main`.**
- Setiap pengerjaan task, fitur, atau perbaikan bug wajib dilakukan di branch terpisah (misal: `feat/T01-setup-dokumen`, `feat/auth-mirna`, `fix/map-radar-amel`).
- **Format commit wajib:** `<ID-Task>: <deskripsi>`
  - Contoh: `T01: setup dokumen fondasi proyek AGENTS, ide, dan ai-log`
  - Contoh: `T04: implementasi edge function gemini vision untuk scan kategori`
- Perubahan digabungkan ke `main` melalui Pull Request / review ketua tim atau anggota terkait.

## 5. Aturan Domain Terkunci
- **3 Kategori Masalah Wajib (Nilai Tetap):** `road_damage`, `sidewalk_hazard`, dan `safety_facility`. Dilarang menambah atau mengubah kode nilai kategori tanpa kesepakatan tim.
- **Tingkat Keparahan:** `Ringan`, `Sedang`, `Bahaya`.
- **Siklus Status:** `Menunggu` → `Diproses` → `Selesai` (transisi ke `Selesai` wajib menyertakan foto bukti perbaikan).

## 6. Aturan Desain & UI (Wajib Seragam)
- **Dilarang keras melakukan hardcode warna sembarangan** (misalnya `Color(0xFF...)` atau `Colors.red` langsung di dalam screen/widget fitur).
- Seluruh Screen dan Widget wajib merujuk ke `AppColors` (`lib/core/app_colors.dart`) serta `Theme.of(context)` (`AppTheme.lightTheme` pada `lib/core/app_theme.dart`).
- Seluruh state loading, kosong, error, badge status/keparahan, dan tombol utama wajib menggunakan komponen bersama di `lib/widgets/` (`AppLoadingView`, `AppEmptyView`, `AppErrorView`, `StatusBadge`, dan `PrimaryButton`).

## Aturan Wajib Pencatatan AI-Log (Otomatis oleh Agen)
Setiap kali selesai mengerjakan satu task, fitur, atau perbaikan bug:
1. Agen WAJIB otomatis menambahkan catatan baru (append, jangan hapus catatan lama) ke berkas docs/ai-log/<NIM_atau_Nama>.md.
2. Isi setiap catatan wajib singkat dan memuat:
   - Tanggal & ID Task (misal: 2026-12-15 | T01 - Setup Dokumen)
   - Prompt Asli: (salin persis perintah pengguna apa adanya, jangan diubah)
   - Tindakan Agen: (maks. 4 baris: ringkasan solusi & daftar file yang diubah)
   - Verifikasi Mahasiswa: [diisi mahasiswa setelah cek di HP & paham kodenya]
3. Dilarang menulis API key, token, atau password ke dalam ai-log.
