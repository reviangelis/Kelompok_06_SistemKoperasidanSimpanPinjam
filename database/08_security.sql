-- =====================================================
-- FILE: 08_security.sql
-- SISTEM KOPERASI DAN SIMPAN PINJAM
-- ROLE DAN PRIVILEGE MANAGEMENT
-- =====================================================


-- =====================================================
-- 1. MEMBUAT GROUP ROLE
-- =====================================================

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'role_koperasi_admin'
    ) THEN
        CREATE ROLE role_koperasi_admin NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'role_koperasi_pengurus'
    ) THEN
        CREATE ROLE role_koperasi_pengurus NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'role_koperasi_kasir'
    ) THEN
        CREATE ROLE role_koperasi_kasir NOLOGIN;
    END IF;

END
$$;


-- =====================================================
-- 2. MENCABUT HAK AKSES DEFAULT PUBLIC
-- =====================================================

REVOKE ALL ON SCHEMA sbd FROM PUBLIC;

REVOKE ALL ON ALL TABLES
IN SCHEMA sbd
FROM PUBLIC;


-- =====================================================
-- 3. MEMBERSIHKAN PRIVILEGE ROLE SEBELUMNYA
-- =====================================================

REVOKE ALL ON SCHEMA sbd
FROM
    role_koperasi_admin,
    role_koperasi_pengurus,
    role_koperasi_kasir;

REVOKE ALL ON ALL TABLES
IN SCHEMA sbd
FROM
    role_koperasi_admin,
    role_koperasi_pengurus,
    role_koperasi_kasir;

REVOKE ALL ON ALL SEQUENCES
IN SCHEMA sbd
FROM
    role_koperasi_admin,
    role_koperasi_pengurus,
    role_koperasi_kasir;


-- =====================================================
-- 4. HAK AKSES ADMIN
-- =====================================================

GRANT USAGE ON SCHEMA sbd
TO role_koperasi_admin;

GRANT ALL PRIVILEGES ON ALL TABLES
IN SCHEMA sbd
TO role_koperasi_admin;

GRANT ALL PRIVILEGES ON ALL SEQUENCES
IN SCHEMA sbd
TO role_koperasi_admin;


-- =====================================================
-- 5. HAK AKSES PENGURUS
-- =====================================================

GRANT USAGE ON SCHEMA sbd
TO role_koperasi_pengurus;

-- Mengelola anggota, jenis simpanan,
-- pinjaman dan jadwal angsuran

GRANT SELECT, INSERT, UPDATE
ON sbd.anggota,
   sbd.jenis_simpanan,
   sbd.pinjaman,
   sbd.jadwal_angsuran
TO role_koperasi_pengurus;

-- Melihat data kas dan transaksi

GRANT SELECT
ON sbd.kas_akun,
   sbd.rekening_simpanan,
   sbd.transaksi_simpanan,
   sbd.pembayaran_angsuran
TO role_koperasi_pengurus;


-- =====================================================
-- 6. HAK AKSES KASIR
-- =====================================================

GRANT USAGE ON SCHEMA sbd
TO role_koperasi_kasir;

-- Membaca data master

GRANT SELECT
ON sbd.anggota,
   sbd.jenis_simpanan,
   sbd.pinjaman,
   sbd.jadwal_angsuran,
   sbd.kas_akun,
   sbd.rekening_simpanan
TO role_koperasi_kasir;

-- Mencatat transaksi simpanan dan pembayaran
-- Kasir hanya boleh menambahkan transaksi,
-- tidak boleh mengubah atau menghapus data transaksi.

GRANT INSERT
ON sbd.transaksi_simpanan,
   sbd.pembayaran_angsuran
TO role_koperasi_kasir;


-- =====================================================
-- 7. PEMERIKSAAN GROUP ROLE
-- =====================================================

SELECT
    rolname,
    rolsuper,
    rolcreaterole,
    rolcreatedb,
    rolcanlogin
FROM pg_roles
WHERE rolname LIKE 'role_koperasi%'
ORDER BY rolname;


-- =====================================================
-- 8. PEMERIKSAAN HAK AKSES TABEL
-- =====================================================

SELECT
    grantee,
    table_name,
    privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'sbd'
AND grantee IN (
    'role_koperasi_admin',
    'role_koperasi_pengurus',
    'role_koperasi_kasir'
)
ORDER BY grantee, table_name, privilege_type;