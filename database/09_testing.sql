-- File: database/09_testing.sql
-- Deskripsi: Validasi katalog constraint dan pengujian integritas data

-- Cek Daftar Constraint pada Schema sbd
SELECT 
    tc.table_name,
    tc.constraint_type,
    tc.constraint_name
FROM information_schema.table_constraints tc
WHERE tc.table_schema = 'sbd'
ORDER BY tc.table_name, tc.constraint_type;

-- Test Case 1: Insert Anggota Valid (Rollback setelah uji)
BEGIN;
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung)
VALUES (99, 'KOP-099', 'Dewi Lestari', '1272019999990099', 'Jl. Mawar No. 1', '081299998888', 'AKTIF', CURRENT_DATE);
ROLLBACK;

-- Test Case 2: Invalid Duplikasi NIK (Ekspektasi error unique constraint)
BEGIN;
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, status_anggota, tgl_gabung)
VALUES (100, 'KOP-100', 'Budi Palsu', '1272011001900001', 'AKTIF', CURRENT_DATE);
ROLLBACK;

-- Test Case 3: Invalid Nominal Transaksi 0 (Ekspektasi error check constraint)
BEGIN;
INSERT INTO sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx)
VALUES (101, 1, 1, 2, 'SETOR', 0.00, CURRENT_DATE);
ROLLBACK;