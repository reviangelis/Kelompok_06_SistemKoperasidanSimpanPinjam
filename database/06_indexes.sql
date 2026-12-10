-- File: database/06_indexes.sql
-- Deskripsi: Pembuatan index untuk optimasi join dan query baseline pada schema sbd

-- 1. Index komposit untuk query baseline di 04_queries.sql (filter jenis_trx & tanggal_trx + join rekening)
CREATE INDEX IF NOT EXISTS idx_trx_simpanan_tgl_jenis_rek
ON sbd.transaksi_simpanan (jenis_trx, tanggal_trx, id_rekening_simpanan);

-- 2. Index untuk mempercepat join rekening_simpanan ke anggota
CREATE INDEX IF NOT EXISTS idx_rekening_simpanan_anggota
ON sbd.rekening_simpanan (id_anggota);

-- 3. Index untuk pencarian pinjaman berdasarkan anggota dan status
CREATE INDEX IF NOT EXISTS idx_pinjaman_anggota_status
ON sbd.pinjaman (id_anggota, status_pinjaman);

-- 4. Index untuk pencarian jadwal angsuran yang belum lunas berdasarkan jatuh tempo
CREATE INDEX IF NOT EXISTS idx_jadwal_angsuran_status_tempo
ON sbd.jadwal_angsuran (status_bayar, jatuh_tempo);

-- Perbarui statistik optimizer PostgreSQL setelah index dibuat
ANALYZE sbd.anggota;
ANALYZE sbd.rekening_simpanan;
ANALYZE sbd.transaksi_simpanan;
ANALYZE sbd.pinjaman;
ANALYZE sbd.jadwal_angsuran;