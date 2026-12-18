-- File: database/09_testing.sql
-- Deskripsi: Validasi katalog constraint dan pengujian integritas data (10 Test Case + Deadlock)

-- Cek Daftar Constraint pada Schema sbd
SELECT 
    tc.table_name,
    tc.constraint_type,
    tc.constraint_name
FROM information_schema.table_constraints tc
WHERE tc.table_schema = 'sbd'
ORDER BY tc.table_name, tc.constraint_type;

-- Test Case 1: Kasus Normal - Insert Anggota Valid (Ekspektasi: BERHASIL)
BEGIN;
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung)
VALUES (99, 'KOP-099', 'Dewi Lestari', '1272019999990099', 'Jl. Mawar No. 1', '081299998888', 'AKTIF', CURRENT_DATE);
ROLLBACK;

-- Test Case 2: Duplikasi UNIQUE - NIK sudah terdaftar (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, status_anggota, tgl_gabung)
VALUES (100, 'KOP-100', 'Budi Palsu', '1272011001900001', 'AKTIF', CURRENT_DATE);
ROLLBACK;

-- Test Case 3: Batas Gagal (CHECK) - Nominal Transaksi 0 (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx)
VALUES (101, 1, 1, 2, 'SETOR', 0.00, CURRENT_DATE);
ROLLBACK;

-- Test Case 4: Constraint CHECK - Status Anggota tidak valid (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, status_anggota, tgl_gabung)
VALUES (102, 'KOP-102', 'Cici Error', '1272010000000102', 'DITAHAN', CURRENT_DATE);
ROLLBACK;

-- Test Case 5: Constraint CHECK - Saldo Kas Negatif (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.kas_akun (id_kas, nama_akun, jenis_kas, saldo_awal, saldo_berjalan)
VALUES (103, 'Kas Minus Uji', 'TUNAI', -50000.00, 0.00);
ROLLBACK;

-- Test Case 6: Batas Gagal (CHECK) - Sisa Pokok > Pokok Pinjaman (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.pinjaman (id_pinjaman, id_anggota, id_kas, id_pengguna, pokok_pinjaman, bunga_persen, tenor_bulan, sisa_pokok, tgl_pengajuan, status_pinjaman)
VALUES (104, 1, 1, 1, 1000000.00, 2.00, 10, 1500000.00, CURRENT_DATE, 'PENDING');
ROLLBACK;

-- Test Case 7: Batas Gagal (CHECK) - Total Pembayaran Angsuran 0 (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.pembayaran_angsuran (id_pembayaran, id_jadwal, id_pinjaman, id_kas, id_pengguna, tgl_bayar, bayar_pokok, bayar_bunga, denda)
VALUES (105, 1, 1, 1, 1, CURRENT_DATE, 0.00, 0.00, 0.00);
ROLLBACK;

-- Test Case 8: Foreign Key Violation - id_anggota tidak ada (Ekspektasi: GAGAL)
BEGIN;
INSERT INTO sbd.rekening_simpanan (id_rekening_simpanan, id_anggota, id_jenis_simpanan, saldo, tgl_buka)
VALUES (106, 99999, 1, 50000.00, CURRENT_DATE);
ROLLBACK;

-- Test Case 9: Transaksi & ROLLBACK (Ekspektasi: Saldo kembali ke nilai awal)
BEGIN;
SELECT id_kas, saldo_berjalan AS saldo_sebelum FROM sbd.kas_akun WHERE id_kas = 1;
UPDATE sbd.kas_akun SET saldo_berjalan = saldo_berjalan + 500000.00 WHERE id_kas = 1;
SELECT id_kas, saldo_berjalan AS saldo_saat_transaksi FROM sbd.kas_akun WHERE id_kas = 1;
ROLLBACK;
SELECT id_kas, saldo_berjalan AS saldo_sesudah_rollback FROM sbd.kas_akun WHERE id_kas = 1;

-- Test Case 10: Uji Hak Akses - Kasir mencoba DELETE anggota (Ekspektasi: GAGAL)
SET ROLE role_koperasi_kasir;
DELETE FROM sbd.anggota WHERE id_anggota = 1;
RESET ROLE;

-- Simulasi Concurrency dengan Deadlock
-- 1. Koneksi A & B (dilakukan bergantian di 2 tab query pgAdmin)
BEGIN;
-- 2. Koneksi A
UPDATE sbd.jadwal_angsuran SET status_bayar = status_bayar WHERE id_jadwal = 1;
-- 3. Koneksi B
UPDATE sbd.pinjaman SET status_pinjaman = status_pinjaman WHERE id_pinjaman = 1;
-- 4. Koneksi A
UPDATE sbd.pinjaman SET status_pinjaman = status_pinjaman WHERE id_pinjaman = 1;
-- 5. Koneksi B
UPDATE sbd.jadwal_angsuran SET status_bayar = status_bayar WHERE id_jadwal = 1;
-- 6. Koneksi A & B
ROLLBACK;