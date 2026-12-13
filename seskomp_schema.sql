-- ============================================================================
-- SESKOMP VIRTUAL OFFICE — SKEMA PANGKALAN DATA LENGKAP (PostgreSQL / Supabase)
-- Versi: 1.0
-- Bahasa Utama: Bahasa Melayu (Sokongan Bahasa Inggeris)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. PENGGUNA, PERANAN & SESI
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(180) UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    role VARCHAR(20) NOT NULL CHECK (role IN ('admin', 'user')),
    allowed_rooms TEXT[] NOT NULL DEFAULT ARRAY['opr', 'meeting', 'finance', 'special_task'],
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE user_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash TEXT UNIQUE NOT NULL,
    user_agent TEXT,
    ip_address VARCHAR(64),
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. KONFIGURASI EMPAT BILIK MAYA & AI VIRTUAL STAFF
CREATE TABLE virtual_rooms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(32) UNIQUE NOT NULL CHECK (code IN ('opr', 'meeting', 'finance', 'special_task')),
    room_name VARCHAR(100) NOT NULL,
    staff_name VARCHAR(80) NOT NULL,
    staff_title VARCHAR(150) NOT NULL,
    staff_status VARCHAR(24) NOT NULL DEFAULT 'Available'
        CHECK (staff_status IN ('Available', 'Listening', 'Processing', 'Working', 'Completed', 'Error')),
    voice_config JSONB NOT NULL DEFAULT '{
        "language": "ms-MY",
        "voice_name": "PERLU DIISI",
        "volume": 1.0,
        "speed": 1.0,
        "muted": false
    }'::jsonb,
    avatar_config JSONB NOT NULL DEFAULT '{
        "mode": "2d",
        "size": "medium",
        "animation_enabled": true
    }'::jsonb,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO virtual_rooms (code, room_name, staff_name, staff_title) VALUES
    ('opr', 'Bilik OPR', 'Suria', 'AI Executive OPR Assistant'),
    ('meeting', 'Bilik Mesyuarat', 'Jane', 'AI Meeting & Secretarial Assistant'),
    ('finance', 'Bilik Akaun', 'Sofie', 'AI Finance & Accounting Assistant'),
    ('special_task', 'Bilik Tugas Khas', 'Maya', 'AI Special Task Assistant')
ON CONFLICT (code) DO NOTHING;

-- 3. PENGURUSAN FOLDER, DOKUMEN & VERSI
CREATE TABLE folders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_code VARCHAR(32) NOT NULL REFERENCES virtual_rooms(code) ON DELETE CASCADE,
    folder_name VARCHAR(120) NOT NULL,
    parent_id UUID REFERENCES folders(id) ON DELETE CASCADE,
    is_system_default BOOLEAN NOT NULL DEFAULT TRUE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (room_code, folder_name, parent_id)
);

CREATE TABLE documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_code VARCHAR(32) NOT NULL REFERENCES virtual_rooms(code),
    folder_id UUID REFERENCES folders(id) ON DELETE SET NULL,
    title VARCHAR(255) NOT NULL DEFAULT 'PERLU DIISI',
    category VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    school_unit VARCHAR(50) CHECK (school_unit IN ('Pentadbiran', 'Kurikulum', 'HEM', 'Kokurikulum', 'PPKI', 'Prasekolah', 'Umum')),
    status VARCHAR(32) NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'pending_approval', 'approved', 'rejected', 'archived')),
    current_version INT NOT NULL DEFAULT 1,
    storage_key TEXT,
    mime_type VARCHAR(120),
    file_size_bytes BIGINT,
    metadata_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    owner_id UUID NOT NULL REFERENCES users(id),
    approved_by UUID REFERENCES users(id),
    approved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE document_versions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
    version_number INT NOT NULL,
    storage_key TEXT,
    snapshot_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    edited_by UUID REFERENCES users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (document_id, version_number)
);

-- 4. MODUL BILIK OPR (SURIA — 15 TEMPLATE)
CREATE TABLE opr_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID UNIQUE NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
    template_id INT NOT NULL CHECK (template_id BETWEEN 1 AND 15),
    activity_title VARCHAR(255) NOT NULL DEFAULT 'PERLU DIISI',
    activity_date VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    activity_time VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    venue VARCHAR(200) NOT NULL DEFAULT 'PERLU DIISI',
    target_group VARCHAR(200) NOT NULL DEFAULT 'PERLU DIISI',
    organizer VARCHAR(200) NOT NULL DEFAULT 'PERLU DIISI',
    summary_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    impact_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    photos_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. MODUL BILIK MESYUARAT (JANE — RAKAMAN, TRANSKRIPSI & MINIT)
CREATE TABLE meeting_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID UNIQUE NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
    meeting_title VARCHAR(255) NOT NULL DEFAULT 'PERLU DIISI',
    meeting_number VARCHAR(80) NOT NULL DEFAULT 'PERLU DIISI',
    meeting_date VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    meeting_time VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    venue VARCHAR(200) NOT NULL DEFAULT 'PERLU DIISI',
    attendees_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    absentees_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    chair_speech TEXT NOT NULL DEFAULT 'PERLU DIISI',
    prev_minutes_confirmation TEXT NOT NULL DEFAULT 'PERLU DIISI',
    matters_arising TEXT NOT NULL DEFAULT 'PERLU DIISI',
    agenda_discussion TEXT NOT NULL DEFAULT 'PERLU DIISI',
    decisions_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    other_matters TEXT NOT NULL DEFAULT 'PERLU DIISI',
    adjournment_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    prepared_by VARCHAR(150) NOT NULL DEFAULT 'PERLU DIISI',
    verified_by VARCHAR(150) NOT NULL DEFAULT 'PERLU DIISI',
    audio_storage_key TEXT,
    transcript_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE meeting_action_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meeting_id UUID NOT NULL REFERENCES meeting_records(id) ON DELETE CASCADE,
    action_description TEXT NOT NULL DEFAULT 'PERLU DIISI',
    responsible_officer VARCHAR(150) NOT NULL DEFAULT 'PERLU DIISI',
    due_date VARCHAR(80) NOT NULL DEFAULT 'PERLU DIISI',
    status VARCHAR(32) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. MODUL BILIK AKAUN (SOFIE — LEJAR, INVOIS, BIL & DRAF CUKAI)
CREATE TABLE financial_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID REFERENCES documents(id) ON DELETE SET NULL,
    tx_type VARCHAR(32) NOT NULL CHECK (tx_type IN ('income', 'expense', 'invoice', 'bill', 'tax_draft')),
    folder_name VARCHAR(80) NOT NULL DEFAULT 'Lejar',
    tx_date DATE NOT NULL,
    doc_no VARCHAR(100) NOT NULL DEFAULT 'PERLU DIISI',
    vendor_or_payer VARCHAR(200) NOT NULL DEFAULT 'PERLU DIISI',
    category VARCHAR(120) NOT NULL,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount >= 0),
    payment_status VARCHAR(40) NOT NULL DEFAULT 'pending_admin'
        CHECK (payment_status IN ('pending_admin', 'unpaid', 'paid_verified', 'tax_draft_review')),
    description TEXT NOT NULL DEFAULT 'PERLU DIISI',
    receipt_storage_key TEXT,
    ocr_extracted_json JSONB,
    admin_confirmed BOOLEAN NOT NULL DEFAULT FALSE,
    confirmed_by UUID REFERENCES users(id),
    confirmed_at TIMESTAMPTZ,
    created_by UUID NOT NULL REFERENCES users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. MODUL BILIK TUGAS KHAS (MAYA — KERTAS KERJA & PROJEK)
CREATE TABLE special_tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID UNIQUE NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
    task_title VARCHAR(255) NOT NULL DEFAULT 'PERLU DIISI',
    objective_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    analysis_text TEXT NOT NULL DEFAULT 'PERLU DIISI',
    implementation_plan TEXT NOT NULL DEFAULT 'PERLU DIISI',
    progress_percent INT NOT NULL DEFAULT 0 CHECK (progress_percent BETWEEN 0 AND 100),
    milestones_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    prepared_by VARCHAR(150) NOT NULL DEFAULT 'PERLU DIISI',
    approved_by_name VARCHAR(150) NOT NULL DEFAULT 'PERLU DIISI',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. AI COMMAND CENTRE & PENYELARASAN RENTAS BILIK
CREATE TABLE ai_commands (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    input_mode VARCHAR(16) NOT NULL CHECK (input_mode IN ('text', 'voice')),
    command_text TEXT NOT NULL,
    primary_room VARCHAR(32) NOT NULL REFERENCES virtual_rooms(code),
    collaborator_rooms TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    attachments_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    draft_output TEXT NOT NULL,
    approval_status VARCHAR(32) NOT NULL DEFAULT 'pending_approval'
        CHECK (approval_status IN ('pending_approval', 'approved', 'rejected')),
    decided_by UUID REFERENCES users(id),
    decided_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. AUDIT LOG, NOTIFIKASI, SINKRONISASI OFFLINE & KONFIGURASI API
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id UUID REFERENCES users(id),
    room_code VARCHAR(32),
    action VARCHAR(64) NOT NULL,
    target_type VARCHAR(64) NOT NULL,
    target_id VARCHAR(120) NOT NULL,
    before_json JSONB,
    after_json JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE sync_queue (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_op_id VARCHAR(120) UNIQUE NOT NULL,
    user_id UUID NOT NULL REFERENCES users(id),
    entity_type VARCHAR(64) NOT NULL,
    payload_json JSONB NOT NULL,
    sync_status VARCHAR(24) NOT NULL DEFAULT 'pending'
        CHECK (sync_status IN ('pending', 'syncing', 'completed', 'failed', 'conflict')),
    error_message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    synced_at TIMESTAMPTZ
);

CREATE TABLE system_integrations (
    service_key VARCHAR(64) PRIMARY KEY,
    display_name VARCHAR(120) NOT NULL,
    provider VARCHAR(80) NOT NULL DEFAULT 'PERLU DIISI',
    is_configured BOOLEAN NOT NULL DEFAULT FALSE,
    last_checked_at TIMESTAMPTZ,
    updated_by UUID REFERENCES users(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- INDEKS PRESTASI CARIAN
CREATE INDEX idx_documents_room_folder ON documents(room_code, folder_id);
CREATE INDEX idx_documents_status ON documents(status);
CREATE INDEX idx_finance_tx_date ON financial_transactions(tx_date DESC);
CREATE INDEX idx_finance_category ON financial_transactions(category);
CREATE INDEX idx_audit_logs_created ON audit_logs(created_at DESC);
