-- File: database/04_queries.sql
-- Deskripsi: Workload inti dan pengukuran baseline kinerja

-- W1: Daftar Rekening dan Saldo Simpanan Anggota Aktif
SELECT 
    a.no_anggota,
    a.nama AS nama_anggota,
    js.nama_simpanan,
    rs.saldo,
    a.status_anggota
FROM sbd.anggota a
JOIN sbd.rekening_simpanan rs ON a.id_anggota = rs.id_anggota
JOIN sbd.jenis_simpanan js ON rs.id_jenis_simpanan = js.id_jenis_simpanan
WHERE a.status_anggota = 'AKTIF'
ORDER BY a.no_anggota, js.id_jenis_simpanan;

-- W2: Transaksi Bisnis Atomik Setoran Simpanan Sukarela
BEGIN;

INSERT INTO sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx, keterangan)
VALUES (7, 4, 1, 2, 'SETOR', 250000.00, CURRENT_DATE, 'Setoran sukarela tambahan Siti')
ON CONFLICT (id_transaksi_simpanan) DO NOTHING;

UPDATE sbd.rekening_simpanan
SET saldo = saldo + 250000.00
WHERE id_rekening_simpanan = 4;

UPDATE sbd.kas_akun
SET saldo_berjalan = saldo_berjalan + 250000.00
WHERE id_kas = 1;

COMMIT;

-- W3: Laporan Rekapitulasi Pinjaman per Status
SELECT 
    status_pinjaman,
    COUNT(*) AS jumlah_pinjaman,
    SUM(pokok_pinjaman) AS total_plafon,
    SUM(sisa_pokok) AS total_sisa_pokok
FROM sbd.pinjaman
GROUP BY status_pinjaman
ORDER BY jumlah_pinjaman DESC;

-- Pengukuran Baseline Kinerja (1x warm-up + 5x pengukuran)
EXPLAIN (ANALYZE, BUFFERS)
SELECT 
    rs.id_anggota,
    ts.jenis_trx,
    COUNT(*) AS frekuensi_trx,
    SUM(ts.jumlah) AS total_nominal
FROM sbd.transaksi_simpanan ts
JOIN sbd.rekening_simpanan rs ON ts.id_rekening_simpanan = rs.id_rekening_simpanan
WHERE ts.tanggal_trx BETWEEN '2026-03-01' AND '2026-08-31'
  AND ts.jenis_trx = 'SETOR'
GROUP BY rs.id_anggota, ts.jenis_trx
ORDER BY total_nominal DESC;