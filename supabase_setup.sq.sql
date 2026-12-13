-- ============================================================================
-- SESKOMP VIRTUAL OFFICE — SKRIP PERSEDIAAN SUPABASE (JADUAL & RLS)
-- Projek: SESKOMP Intergrated VO (igqhtnqbbeskbzksrtkj)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Jadual Dokumen Berpusat (Dashboard & Folder)
CREATE TABLE IF NOT EXISTS public.vo_documents (
    id TEXT PRIMARY KEY,
    room_name TEXT NOT NULL,
    folder_name TEXT NOT NULL,
    title TEXT NOT NULL DEFAULT 'PERLU DIISI',
    category TEXT NOT NULL DEFAULT 'PERLU DIISI',
    file_name TEXT DEFAULT 'PERLU DIISI',
    status TEXT NOT NULL DEFAULT 'Draf / Semakan',
    owner_email TEXT DEFAULT 'sistem',
    payload_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual Rekod OPR (Suria)
CREATE TABLE IF NOT EXISTS public.vo_opr_records (
    id TEXT PRIMARY KEY,
    folder_name TEXT NOT NULL DEFAULT 'Program Sekolah',
    template_id INT NOT NULL DEFAULT 1,
    data_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    photos_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual Minit Mesyuarat (Jane)
CREATE TABLE IF NOT EXISTS public.vo_meeting_records (
    id TEXT PRIMARY KEY,
    folder_name TEXT NOT NULL DEFAULT 'Minit Mesyuarat',
    meeting_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    transcript_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    has_audio BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual Transaksi Kewangan (Sofie)
CREATE TABLE IF NOT EXISTS public.vo_financial_transactions (
    id TEXT PRIMARY KEY,
    tx_type TEXT NOT NULL,
    folder_name TEXT NOT NULL DEFAULT 'Lejar',
    tx_date DATE NOT NULL,
    doc_no TEXT NOT NULL DEFAULT 'PERLU DIISI',
    vendor_name TEXT NOT NULL DEFAULT 'PERLU DIISI',
    category_name TEXT NOT NULL,
    amount NUMERIC(14, 2) NOT NULL DEFAULT 0,
    status_label TEXT NOT NULL DEFAULT 'Menunggu Pengesahan Admin',
    description_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    admin_confirmed BOOLEAN NOT NULL DEFAULT FALSE,
    payload_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual Tugasan Khas & Kertas Kerja (Maya)
CREATE TABLE IF NOT EXISTS public.vo_special_tasks (
    id TEXT PRIMARY KEY,
    folder_name TEXT NOT NULL DEFAULT 'Kertas Kerja',
    status_label TEXT NOT NULL DEFAULT 'Dalam Pelaksanaan',
    doc_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual AI Command Centre
CREATE TABLE IF NOT EXISTS public.vo_command_tasks (
    id TEXT PRIMARY KEY,
    command_text TEXT NOT NULL,
    primary_staff TEXT NOT NULL,
    primary_room TEXT NOT NULL,
    draft_result TEXT NOT NULL,
    approval_status TEXT NOT NULL DEFAULT 'Menunggu Kelulusan Admin',
    payload_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Jadual Audit Log
CREATE TABLE IF NOT EXISTS public.vo_audit_logs (
    id TEXT PRIMARY KEY,
    actor_email TEXT NOT NULL DEFAULT 'sistem',
    action_code TEXT NOT NULL,
    detail_text TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Aktifkan RLS pada semua jadual
ALTER TABLE public.vo_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_opr_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_meeting_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_financial_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_special_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_command_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vo_audit_logs ENABLE ROW LEVEL SECURITY;

-- Polisi akses asas untuk klien Publishable Key (boleh diperketatkan mengikut auth.uid() kemudian)
DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOR tbl IN
        SELECT unnest(ARRAY[
            'vo_documents',
            'vo_opr_records',
            'vo_meeting_records',
            'vo_financial_transactions',
            'vo_special_tasks',
            'vo_command_tasks',
            'vo_audit_logs'
        ])
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS "allow_anon_select_%s" ON public.%I;', tbl, tbl);
        EXECUTE format('DROP POLICY IF EXISTS "allow_anon_insert_%s" ON public.%I;', tbl, tbl);
        EXECUTE format('DROP POLICY IF EXISTS "allow_anon_update_%s" ON public.%I;', tbl, tbl);
        EXECUTE format('DROP POLICY IF EXISTS "allow_anon_delete_%s" ON public.%I;', tbl, tbl);

        EXECUTE format('CREATE POLICY "allow_anon_select_%s" ON public.%I FOR SELECT TO anon, authenticated USING (true);', tbl, tbl);
        EXECUTE format('CREATE POLICY "allow_anon_insert_%s" ON public.%I FOR INSERT TO anon, authenticated WITH CHECK (true);', tbl, tbl);
        EXECUTE format('CREATE POLICY "allow_anon_update_%s" ON public.%I FOR UPDATE TO anon, authenticated USING (true) WITH CHECK (true);', tbl, tbl);
        EXECUTE format('CREATE POLICY "allow_anon_delete_%s" ON public.%I FOR DELETE TO anon, authenticated USING (true);', tbl, tbl);
    END LOOP;
END $$;