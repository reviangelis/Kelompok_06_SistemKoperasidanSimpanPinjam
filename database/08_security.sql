-- File: database/08_security.sql
-- Deskripsi: Pengaturan role dan hak akses (GRANT/REVOKE) pada schema sbd
-- Catatan: Menggunakan NOLOGIN group role agar tidak menyimpan password di dalam script

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_koperasi_admin') THEN
        CREATE ROLE role_koperasi_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_koperasi_pengurus') THEN
        CREATE ROLE role_koperasi_pengurus NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_koperasi_kasir') THEN
        CREATE ROLE role_koperasi_kasir NOLOGIN;
    END IF;
END
$$;

-- Cabut hak akses default dari PUBLIC pada schema sbd
REVOKE ALL ON SCHEMA sbd FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA sbd FROM PUBLIC;

-- Hak akses ADMIN: akses penuh ke seluruh tabel dan view pada schema sbd
GRANT USAGE ON SCHEMA sbd TO role_koperasi_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA sbd TO role_koperasi_admin;

-- Hak akses PENGURUS: kelola anggota, jenis simpanan, dan persetujuan pinjaman
GRANT USAGE ON SCHEMA sbd TO role_koperasi_pengurus;
GRANT SELECT, INSERT, UPDATE ON sbd.anggota, sbd.jenis_simpanan, sbd.pinjaman, sbd.jadwal_angsuran TO role_koperasi_pengurus;
GRANT SELECT ON sbd.kas_akun, sbd.rekening_simpanan, sbd.transaksi_simpanan, sbd.pembayaran_angsuran TO role_koperasi_pengurus;
GRANT SELECT ON ALL TABLES IN SCHEMA sbd TO role_koperasi_pengurus;

-- Hak akses KASIR: baca master & catat transaksi simpanan serta pembayaran angsuran
GRANT USAGE ON SCHEMA sbd TO role_koperasi_kasir;
GRANT SELECT ON sbd.anggota, sbd.jenis_simpanan, sbd.pinjaman, sbd.jadwal_angsuran TO role_koperasi_kasir;
GRANT SELECT, INSERT, UPDATE ON sbd.rekening_simpanan, sbd.transaksi_simpanan, sbd.pembayaran_angsuran, sbd.kas_akun TO role_koperasi_kasir;

-- Cek ringkasan hak akses tabel pada schema sbd
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'sbd'
  AND grantee IN ('role_koperasi_admin', 'role_koperasi_pengurus', 'role_koperasi_kasir')
ORDER BY grantee, table_name, privilege_type;