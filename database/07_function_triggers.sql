-- =====================================================
-- FILE: 07_function_triggers.sql
-- SISTEM KOPERASI DAN SIMPAN PINJAM
-- Function, Trigger, dan Audit Trail
-- =====================================================


-- =====================================================
-- 1. VALIDASI TRANSAKSI SIMPANAN
-- =====================================================

CREATE OR REPLACE FUNCTION sbd.fn_validasi_transaksi_simpanan()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_bisa_ditarik BOOLEAN;
    v_saldo_sekarang NUMERIC(15,2);
    v_nama_simpanan VARCHAR(80);
BEGIN

    SELECT
        js.bisa_ditarik,
        rs.saldo,
        js.nama_simpanan
    INTO
        v_bisa_ditarik,
        v_saldo_sekarang,
        v_nama_simpanan
    FROM sbd.rekening_simpanan rs
    JOIN sbd.jenis_simpanan js
        ON rs.id_jenis_simpanan = js.id_jenis_simpanan
    WHERE rs.id_rekening_simpanan = NEW.id_rekening_simpanan;

    IF NEW.jenis_trx = 'TARIK' THEN

        IF v_bisa_ditarik = FALSE THEN
            RAISE EXCEPTION
            'Jenis simpanan "%" tidak dapat ditarik.',
            v_nama_simpanan;
        END IF;

        IF v_saldo_sekarang < NEW.jumlah THEN
            RAISE EXCEPTION
            'Saldo tidak mencukupi untuk penarikan.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


DROP TRIGGER IF EXISTS trg_validasi_transaksi_simpanan
ON sbd.transaksi_simpanan;

CREATE TRIGGER trg_validasi_transaksi_simpanan
BEFORE INSERT ON sbd.transaksi_simpanan
FOR EACH ROW
EXECUTE FUNCTION sbd.fn_validasi_transaksi_simpanan();


-- =====================================================
-- 2. VALIDASI PENGAJUAN PINJAMAN
-- =====================================================

CREATE OR REPLACE FUNCTION sbd.fn_validasi_pengajuan_pinjaman()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status_anggota VARCHAR(20);
BEGIN

    SELECT status_anggota
    INTO v_status_anggota
    FROM sbd.anggota
    WHERE id_anggota = NEW.id_anggota;

    IF v_status_anggota IS DISTINCT FROM 'AKTIF' THEN
        RAISE EXCEPTION
        'Pengajuan pinjaman ditolak: status anggota tidak aktif.';
    END IF;

    RETURN NEW;
END;
$$;


DROP TRIGGER IF EXISTS trg_validasi_pengajuan_pinjaman
ON sbd.pinjaman;

CREATE TRIGGER trg_validasi_pengajuan_pinjaman
BEFORE INSERT ON sbd.pinjaman
FOR EACH ROW
EXECUTE FUNCTION sbd.fn_validasi_pengajuan_pinjaman();


-- =====================================================
-- 3. MEMBUAT TABEL AUDIT LOG
-- =====================================================

CREATE TABLE IF NOT EXISTS sbd.audit_log (
    id_audit BIGSERIAL PRIMARY KEY,
    schema_nama VARCHAR(64) NOT NULL,
    table_nama VARCHAR(64) NOT NULL,
    operation VARCHAR(10) NOT NULL
        CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    changed_by TEXT NOT NULL DEFAULT CURRENT_USER,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    old_data JSONB,
    new_data JSONB
);


-- Index audit log

CREATE INDEX IF NOT EXISTS idx_audit_log_table_time
ON sbd.audit_log (table_nama, changed_at DESC);


-- =====================================================
-- 4. FUNCTION AUDIT TRAIL
-- SECURITY DEFINER
-- =====================================================

CREATE OR REPLACE FUNCTION sbd.fn_audit_log()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, sbd
AS $$
DECLARE
    v_actor TEXT;
BEGIN

    v_actor := COALESCE(
        NULLIF(current_setting('role', true), 'none'),
        session_user::TEXT
    );

    IF TG_OP = 'INSERT' THEN

        INSERT INTO sbd.audit_log (
            schema_nama,
            table_nama,
            operation,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            TG_OP,
            v_actor,
            NOW(),
            NULL,
            to_jsonb(NEW)
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN

        INSERT INTO sbd.audit_log (
            schema_nama,
            table_nama,
            operation,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            TG_OP,
            v_actor,
            NOW(),
            to_jsonb(OLD),
            to_jsonb(NEW)
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN

        INSERT INTO sbd.audit_log (
            schema_nama,
            table_nama,
            operation,
            changed_by,
            changed_at,
            old_data,
            new_data
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            TG_OP,
            v_actor,
            NOW(),
            to_jsonb(OLD),
            NULL
        );

        RETURN OLD;

    END IF;

    RETURN NULL;
END;
$$;


-- Membatasi akses langsung ke function audit

REVOKE ALL
ON FUNCTION sbd.fn_audit_log()
FROM PUBLIC;


-- =====================================================
-- 5. TRIGGER AUDIT ANGGOTA
-- =====================================================

DROP TRIGGER IF EXISTS trg_audit_anggota
ON sbd.anggota;

CREATE TRIGGER trg_audit_anggota
AFTER INSERT OR UPDATE OR DELETE
ON sbd.anggota
FOR EACH ROW
EXECUTE FUNCTION sbd.fn_audit_log();


-- =====================================================
-- 6. TRIGGER AUDIT PINJAMAN
-- =====================================================

DROP TRIGGER IF EXISTS trg_audit_pinjaman
ON sbd.pinjaman;

CREATE TRIGGER trg_audit_pinjaman
AFTER INSERT OR UPDATE OR DELETE
ON sbd.pinjaman
FOR EACH ROW
EXECUTE FUNCTION sbd.fn_audit_log();


-- =====================================================
-- 7. PEMERIKSAAN AUDIT TRAIL
-- =====================================================

SELECT
    id_audit,
    table_nama,
    operation,
    changed_by,
    changed_at,
    old_data,
    new_data
FROM sbd.audit_log
ORDER BY id_audit DESC;