-- ============================================================
-- TBScan — Supabase PostgreSQL Schema (idempotent / safe re-run)
-- Jalankan di: Supabase Dashboard → SQL Editor
-- ============================================================

-- ── Extensions ────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ── ENUM Types ─────────────────────────────────────────────
DO $$ BEGIN
  CREATE TYPE user_role AS ENUM ('admin', 'tenaga_medis', 'dokter', 'kader');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Tambah 'tenaga_medis' jika enum sudah ada tapi belum punya value ini
DO $$ BEGIN
  ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'tenaga_medis';
EXCEPTION WHEN others THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE gender_type AS ENUM ('L', 'P');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
  CREATE TYPE diagnosis_label AS ENUM ('TB POSITIF', 'NORMAL');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================
-- TABLE: profiles
-- ============================================================
CREATE TABLE IF NOT EXISTS public.profiles (
    id          UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    name        TEXT        NOT NULL,
    email       TEXT        NOT NULL,
    role        TEXT        NOT NULL DEFAULT 'tenaga_medis',
    faskes      TEXT,
    photo_url   TEXT,
    birth_date  TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Tambah kolom birth_date jika tabel sudah ada tapi kolom belum ada
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS birth_date TEXT;

-- Trigger: auto-create profile saat user baru register
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, name, email, role)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'name', 'User Baru'),
        COALESCE(NEW.email, ''),
        COALESCE(NEW.raw_user_meta_data->>'role', 'tenaga_medis')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Trigger: auto-update updated_at
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- TABLE: patients
-- (Kolom sesuai PatientModel di Flutter: name, birth_place,
--  birth_date, gender, created_by)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.patients (
    id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        TEXT        NOT NULL,
    birth_place TEXT        NOT NULL DEFAULT '',
    birth_date  TEXT        NOT NULL DEFAULT '',
    gender      TEXT        NOT NULL CHECK (gender IN ('L', 'P')),
    created_by  UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

DROP TRIGGER IF EXISTS update_patients_updated_at ON public.patients;
CREATE TRIGGER update_patients_updated_at
    BEFORE UPDATE ON public.patients
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

CREATE INDEX IF NOT EXISTS idx_patients_created_by ON public.patients(created_by);
CREATE INDEX IF NOT EXISTS idx_patients_created_at ON public.patients(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_patients_name       ON public.patients(name);

-- ============================================================
-- TABLE: examinations
-- ============================================================
CREATE TABLE IF NOT EXISTS public.examinations (
    id              UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    patient_id      UUID        NOT NULL REFERENCES public.patients(id) ON DELETE CASCADE,
    patient_name    TEXT        NOT NULL,
    xray_url        TEXT        NOT NULL,
    heatmap_url     TEXT,
    label           TEXT        NOT NULL DEFAULT 'NORMAL'
                                CHECK (label IN ('TB POSITIF', 'NORMAL')),
    confidence      NUMERIC(5,2) NOT NULL DEFAULT 0.0
                                 CHECK (confidence >= 0 AND confidence <= 100),
    recommendation  TEXT        NOT NULL DEFAULT '',
    created_by      UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_examinations_created_by  ON public.examinations(created_by);
CREATE INDEX IF NOT EXISTS idx_examinations_patient_id  ON public.examinations(patient_id);
CREATE INDEX IF NOT EXISTS idx_examinations_label       ON public.examinations(label);
CREATE INDEX IF NOT EXISTS idx_examinations_created_at  ON public.examinations(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_examinations_user_created
    ON public.examinations(created_by, created_at DESC);

-- ============================================================
-- TABLE: scan_logs
-- ============================================================
CREATE TABLE IF NOT EXISTS public.scan_logs (
    id           UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    user_name    TEXT        NOT NULL,
    patient_id   UUID        REFERENCES public.patients(id) ON DELETE SET NULL,
    patient_name TEXT,
    status       TEXT        NOT NULL CHECK (status IN ('berhasil', 'gagal')),
    error_msg    TEXT,
    exam_id      UUID        REFERENCES public.examinations(id) ON DELETE SET NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_scan_logs_user_id    ON public.scan_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_scan_logs_created_at ON public.scan_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_scan_logs_status     ON public.scan_logs(status);

-- ============================================================
-- VIEWS
-- ============================================================
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
    created_by,
    COUNT(*)                                          AS total_scans,
    COUNT(*) FILTER (WHERE label = 'TB POSITIF')      AS tb_positive,
    COUNT(*) FILTER (WHERE label = 'NORMAL')           AS total_normal,
    ROUND(
        COUNT(*) FILTER (WHERE label = 'TB POSITIF')::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 1
    )                                                 AS tb_rate_percent,
    MAX(created_at)                                   AS last_scan_at
FROM public.examinations
GROUP BY created_by;

CREATE OR REPLACE VIEW public.admin_scan_stats AS
SELECT
    COUNT(*)                                          AS total_scan,
    COUNT(*) FILTER (WHERE status = 'berhasil')       AS total_berhasil,
    COUNT(*) FILTER (WHERE status = 'gagal')          AS total_gagal,
    (SELECT COUNT(DISTINCT user_id) FROM public.scan_logs) AS total_pengguna_aktif
FROM public.scan_logs;

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================
ALTER TABLE public.profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.patients     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.examinations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scan_logs    ENABLE ROW LEVEL SECURITY;

-- Helper function: cek apakah user saat ini adalah admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$ LANGUAGE sql SECURITY DEFINER;

-- ── Profiles ──────────────────────────────────────────────
DROP POLICY IF EXISTS "profiles: bisa baca milik sendiri"  ON public.profiles;
CREATE POLICY "profiles: bisa baca milik sendiri"
    ON public.profiles FOR SELECT
    USING (auth.uid() = id OR public.is_admin());

DROP POLICY IF EXISTS "profiles: bisa update milik sendiri" ON public.profiles;
CREATE POLICY "profiles: bisa update milik sendiri"
    ON public.profiles FOR UPDATE
    USING (auth.uid() = id OR public.is_admin());

DROP POLICY IF EXISTS "profiles: insert sendiri" ON public.profiles;
CREATE POLICY "profiles: insert sendiri"
    ON public.profiles FOR INSERT
    WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles: admin bisa delete" ON public.profiles;
CREATE POLICY "profiles: admin bisa delete"
    ON public.profiles FOR DELETE
    USING (public.is_admin());

-- ── Patients ──────────────────────────────────────────────
DROP POLICY IF EXISTS "patients: bisa baca milik sendiri"   ON public.patients;
CREATE POLICY "patients: bisa baca milik sendiri"
    ON public.patients FOR SELECT
    USING (created_by = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "patients: authenticated bisa insert" ON public.patients;
CREATE POLICY "patients: authenticated bisa insert"
    ON public.patients FOR INSERT
    WITH CHECK (auth.uid() = created_by);

DROP POLICY IF EXISTS "patients: bisa update milik sendiri" ON public.patients;
CREATE POLICY "patients: bisa update milik sendiri"
    ON public.patients FOR UPDATE
    USING (created_by = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "patients: bisa delete milik sendiri" ON public.patients;
CREATE POLICY "patients: bisa delete milik sendiri"
    ON public.patients FOR DELETE
    USING (created_by = auth.uid() OR public.is_admin());

-- ── Examinations ──────────────────────────────────────────
DROP POLICY IF EXISTS "examinations: bisa baca milik sendiri"   ON public.examinations;
CREATE POLICY "examinations: bisa baca milik sendiri"
    ON public.examinations FOR SELECT
    USING (created_by = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "examinations: authenticated bisa insert" ON public.examinations;
CREATE POLICY "examinations: authenticated bisa insert"
    ON public.examinations FOR INSERT
    WITH CHECK (auth.uid() = created_by);

DROP POLICY IF EXISTS "examinations: admin bisa update"         ON public.examinations;
CREATE POLICY "examinations: admin bisa update"
    ON public.examinations FOR UPDATE
    USING (public.is_admin());

DROP POLICY IF EXISTS "examinations: admin bisa delete"         ON public.examinations;
CREATE POLICY "examinations: admin bisa delete"
    ON public.examinations FOR DELETE
    USING (created_by = auth.uid() OR public.is_admin());

-- ── Scan Logs ─────────────────────────────────────────────
DROP POLICY IF EXISTS "scan_logs: bisa baca milik sendiri" ON public.scan_logs;
CREATE POLICY "scan_logs: bisa baca milik sendiri"
    ON public.scan_logs FOR SELECT
    USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "scan_logs: authenticated bisa insert" ON public.scan_logs;
CREATE POLICY "scan_logs: authenticated bisa insert"
    ON public.scan_logs FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- ============================================================
-- STORAGE BUCKETS
-- ============================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
    ('xray-images',    'xray-images',    false, 10485760,
     ARRAY['image/jpeg','image/png','image/webp']),
    ('heatmap-images', 'heatmap-images', false, 5242880,
     ARRAY['image/jpeg','image/png'])
ON CONFLICT (id) DO NOTHING;

-- Storage RLS: xray-images
DROP POLICY IF EXISTS "xray: user upload milik sendiri" ON storage.objects;
CREATE POLICY "xray: user upload milik sendiri"
    ON storage.objects FOR INSERT
    WITH CHECK (
        bucket_id = 'xray-images'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

DROP POLICY IF EXISTS "xray: user baca milik sendiri" ON storage.objects;
CREATE POLICY "xray: user baca milik sendiri"
    ON storage.objects FOR SELECT
    USING (
        bucket_id = 'xray-images'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

DROP POLICY IF EXISTS "xray: user delete milik sendiri" ON storage.objects;
CREATE POLICY "xray: user delete milik sendiri"
    ON storage.objects FOR DELETE
    USING (
        bucket_id = 'xray-images'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Storage RLS: heatmap-images
DROP POLICY IF EXISTS "heatmap: user upload milik sendiri" ON storage.objects;
CREATE POLICY "heatmap: user upload milik sendiri"
    ON storage.objects FOR INSERT
    WITH CHECK (
        bucket_id = 'heatmap-images'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

DROP POLICY IF EXISTS "heatmap: user baca milik sendiri" ON storage.objects;
CREATE POLICY "heatmap: user baca milik sendiri"
    ON storage.objects FOR SELECT
    USING (
        bucket_id = 'heatmap-images'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );
