-- File: database/05.views.sql
-- Deskripsi: View pelaporan simpanan, pinjaman, dan tagihan angsuran pada schema sbd

-- View dan Materialized View
-- View
-- 1. View rekap saldo simpanan per anggota aktif
CREATE OR REPLACE VIEW sbd.v_rekap_simpanan_anggota AS
SELECT 
    a.id_anggota,
    a.no_anggota,
    a.nama AS nama_anggota,
    a.status_anggota,
    COUNT(rs.id_rekening_simpanan) AS jumlah_rekening,
    COALESCE(SUM(rs.saldo), 0.00) AS total_saldo_simpanan
FROM sbd.anggota a
LEFT JOIN sbd.rekening_simpanan rs ON a.id_anggota = rs.id_anggota
WHERE a.status_anggota = 'AKTIF'
GROUP BY a.id_anggota, a.no_anggota, a.nama, a.status_anggota;

-- 2. View rincian pinjaman aktif beserta sisa jadwal cicilan
CREATE OR REPLACE VIEW sbd.v_monitoring_pinjaman AS
SELECT 
    p.id_pinjaman,
    a.no_anggota,
    a.nama AS nama_peminjam,
    p.pokok_pinjaman,
    p.bunga_persen,
    p.tenor_bulan,
    p.sisa_pokok,
    p.tgl_cair,
    p.status_pinjaman,
    COUNT(ja.id_jadwal) FILTER (WHERE ja.status_bayar <> 'LUNAS') AS sisa_angsuran_bulan,
    COALESCE(SUM(ja.tagihan_pokok + ja.tagihan_bunga) FILTER (WHERE ja.status_bayar <> 'LUNAS'), 0.00) AS total_sisa_tagihan
FROM sbd.pinjaman p
JOIN sbd.anggota a ON p.id_anggota = a.id_anggota
LEFT JOIN sbd.jadwal_angsuran ja ON p.id_pinjaman = ja.id_pinjaman
WHERE p.status_pinjaman = 'DISETUJUI'
GROUP BY p.id_pinjaman, a.no_anggota, a.nama, p.pokok_pinjaman, p.bunga_persen, p.tenor_bulan, p.sisa_pokok, p.tgl_cair, p.status_pinjaman;

-- 3. View jadwal angsuran yang belum lunas
CREATE OR REPLACE VIEW sbd.v_tagihan_angsuran_berjalan AS
SELECT 
    ja.id_jadwal,
    p.id_pinjaman,
    a.no_anggota,
    a.nama AS nama_anggota,
    ja.angsuran_ke,
    ja.jatuh_tempo,
    ja.tagihan_pokok,
    ja.tagihan_bunga,
    (ja.tagihan_pokok + ja.tagihan_bunga) AS total_tagihan,
    ja.status_bayar
FROM sbd.jadwal_angsuran ja
JOIN sbd.pinjaman p ON ja.id_pinjaman = p.id_pinjaman
JOIN sbd.anggota a ON p.id_anggota = a.id_anggota
WHERE ja.status_bayar IN ('BELUM_BAYAR', 'SEBAGIAN');

-- Materialized View
-- 1. Materialized View untuk melihat pinjaman yang sudah dibagar sesuai dengan jadwal
CREATE MATERIALIZED VIEW IF NOT EXISTS sbd.mv_jadwal_pinjaman AS
SELECT a.id_anggota, a.nama , ja.jatuh_tempo, ja.tagihan_pokok, ja.tagihan_bunga
FROM sbd.jadwal_angsuran ja
LEFT JOIN sbd.pinjaman p ON ja.id_pinjaman = p.id_pinjaman
LEFT JOIN sbd.anggota a ON p.id_anggota = a.id_anggota
WHERE ja.status_bayar = 'BELUM_BAYAR'

-- select menggunakan materialized view
SELECT * FROM sbd.mv_jadwal_pinjaman
-- Materialized View di refresh setelaah dilakukan perubahan terhadap tabel yang menjadi referensinya.
-- Hal ini dilakukan untuk memastikan bahwa data yang ada di Materialized View selalu merupakan data terbaru.

-- UPSERT menggunakan ON CONFLICT
BEGIN;
INSERT INTO sbd.anggota(id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung) VALUES
(1, 'KOP-001', 'Budi Santoso', '1272011001900001', 'Jl. Merdeka No. 12', '081234567801', 'NONAKTIF', '2026-01-05')
ON CONFLICT(id_anggota) DO UPDATE SET status_anggota = EXCLUDED.status_anggota;
SELECT * FROM sbd.anggota WHERE id_anggota = 1;
ROLLBACK;

-- BULK LOADING menggunakan copy
CREATE TABLE IF NOT EXISTS sbd.staging_anggota (id_anggota BIGINT, no_anggota VARCHAR(30), nama VARCHAR(120), nik VARCHAR(20), alamat TEXT, no_hp VARCHAR(20), status_anggota VARCHAR(20), tgl_gabung DATE);
-- Jalankan di psql, bukan Query Tool:
-- \copy sbd.staging_anggota FROM 'anggota.csv' WITH (FORMAT csv, HEADER true)
-- CSV: id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung
-- 1, 'KOP-001', 'iti Santoso', '1272011001900001', 'Jl. Merdeka No. 12', '081234567809', 'AKTIF', '2026-01-05'
--2, 'KOP-002', 'Lastri Aminah',  '1272025505920002', 'Jl. Sudirman No. 45','081234567812', 'AKTIF', '2026-01-10'
--3, 'KOP-003', 'ASri Wijaya',  '1272031208880003', 'Jl. Melati No. 8',   '081234567815', 'AKTIF', '2025-06-15'

BEGIN;
INSERT INTO sbd.anggota(id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung)
SELECT id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung FROM sbd.staging_anggota
ON CONFLICT(id_anggota) DO UPDATE SET
 no_anggota = EXCLUDED.no_anggota, nama = EXCLUDED.nama, nik = EXCLUDED.nik, alamat = EXCLUDED.alamat, no_hp = EXCLUDED.no_hp, status_anggota = EXCLUDED.status_anggota, tgl_gabung = EXCLUDED.tgl_gabung;
SELECT * FROM sbd.anggota;
ROLLBACK;