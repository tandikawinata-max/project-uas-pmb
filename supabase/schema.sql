-- ============================================================================
-- CekJalan — Skema Database PostgreSQL, Storage Bucket, & Row Level Security
-- ============================================================================

-- Ekstensi UUID (biasanya sudah aktif di Supabase)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Tabel: profiles
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  email text NOT NULL,
  role text NOT NULL DEFAULT 'Pelapor' CHECK (role IN ('Pelapor', 'Petugas')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS avatar_url text NULL;

-- ----------------------------------------------------------------------------
-- 2. Tabel: reports
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text NOT NULL,
  category text NOT NULL CHECK (category IN ('road_damage', 'sidewalk_hazard', 'safety_facility')),
  severity text NOT NULL CHECK (severity IN ('Ringan', 'Sedang', 'Bahaya')),
  status text NOT NULL DEFAULT 'Menunggu' CHECK (status IN ('Menunggu', 'Diproses', 'Selesai')),
  image_url text NOT NULL,
  proof_image_url text NULL,
  latitude double precision NOT NULL,
  longitude double precision NOT NULL,
  address_label text NULL,
  cv_suggested_category text NULL CHECK (
    cv_suggested_category IS NULL OR
    cv_suggested_category IN ('road_damage', 'sidewalk_hazard', 'safety_facility')
  ),
  is_cv_corrected boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_reports_user_id ON public.reports(user_id);
CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports(status);
CREATE INDEX IF NOT EXISTS idx_reports_category ON public.reports(category);
CREATE INDEX IF NOT EXISTS idx_reports_created_at ON public.reports(created_at DESC);

-- ----------------------------------------------------------------------------
-- 3. Tabel: report_followups
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.report_followups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  report_id uuid NOT NULL REFERENCES public.reports(id) ON DELETE CASCADE,
  petugas_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  previous_status text NOT NULL CHECK (previous_status IN ('Menunggu', 'Diproses', 'Selesai')),
  new_status text NOT NULL CHECK (new_status IN ('Menunggu', 'Diproses', 'Selesai')),
  note text NOT NULL,
  proof_image_url text NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_report_followups_report_id ON public.report_followups(report_id);

-- ----------------------------------------------------------------------------
-- 4. Fungsi Bantu: updated_at & Cek Peran Petugas
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_profiles_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_reports_updated_at ON public.reports;
CREATE TRIGGER trg_reports_updated_at
  BEFORE UPDATE ON public.reports
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.is_petugas()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'Petugas'
  );
$$;

-- ----------------------------------------------------------------------------
-- 5. Row Level Security (RLS) untuk Pelapor & Petugas
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_followups ENABLE ROW LEVEL SECURITY;

-- Policies: profiles
DROP POLICY IF EXISTS "profiles_select_authenticated" ON public.profiles;
CREATE POLICY "profiles_select_authenticated"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Policies: reports
DROP POLICY IF EXISTS "reports_select_authenticated" ON public.reports;
CREATE POLICY "reports_select_authenticated"
  ON public.reports FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "reports_insert_own" ON public.reports;
CREATE POLICY "reports_insert_own"
  ON public.reports FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "reports_update_petugas_only" ON public.reports;
CREATE POLICY "reports_update_petugas_only"
  ON public.reports FOR UPDATE
  TO authenticated
  USING (public.is_petugas())
  WITH CHECK (
    public.is_petugas()
    AND (status <> 'Selesai' OR proof_image_url IS NOT NULL)
  );

-- Policies: report_followups
DROP POLICY IF EXISTS "followups_select_authenticated" ON public.report_followups;
CREATE POLICY "followups_select_authenticated"
  ON public.report_followups FOR SELECT
  TO authenticated
  USING (true);

DROP POLICY IF EXISTS "followups_insert_petugas_only" ON public.report_followups;
CREATE POLICY "followups_insert_petugas_only"
  ON public.report_followups FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = petugas_id
    AND public.is_petugas()
    AND (new_status <> 'Selesai' OR proof_image_url IS NOT NULL)
  );

-- ----------------------------------------------------------------------------
-- 6. Storage Bucket & Policies: report-images
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES ('report-images', 'report-images', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public;

DROP POLICY IF EXISTS "avatars_select_own" ON storage.objects;
CREATE POLICY "avatars_select_own"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "avatars_insert_own" ON storage.objects;
CREATE POLICY "avatars_insert_own"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "avatars_update_own" ON storage.objects;
CREATE POLICY "avatars_update_own"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "report_images_select_public" ON storage.objects;
CREATE POLICY "report_images_select_public"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (bucket_id = 'report-images');

DROP POLICY IF EXISTS "report_images_insert_issues" ON storage.objects;
CREATE POLICY "report_images_insert_issues"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'report-images'
    AND (storage.foldername(name))[1] = 'issues'
  );

DROP POLICY IF EXISTS "report_images_insert_proofs_petugas" ON storage.objects;
CREATE POLICY "report_images_insert_proofs_petugas"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'report-images'
    AND (storage.foldername(name))[1] = 'proofs'
    AND public.is_petugas()
  );
