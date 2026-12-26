-- File: database/04_queries.sql
-- Deskripsi: Workload inti dan pengukuran baseline kinerja

-- W1: Daftar Rekening dan Saldo Simpanan Anggota Aktif
-- SQL LANJUTAN
-- 1. Join antara rekening_simpanan dengan anggota
SELECT a.nama, rs.id_rekening_simpanan, js.kode_simpanan AS tipe, rs.saldo 
FROM sbd.rekening_simpanan rs  
LEFT JOIN sbd.anggota a ON rs.id_anggota = a.id_anggota
LEFT JOIN sbd.jenis_simpanan js ON rs.id_jenis_simpanan = js.id_jenis_simpanan; 

-- 2. CTE menghitung banyak transaksi yang tipe tarik pada setiap anggota
WITH filter as (
    SELECT id_rekening_simpanan, COUNT(id_transaksi_simpanan) banyak_transaksi
    FROM sbd.transaksi_simpanan WHERE jenis_trx = 'TARIK'
    GROUP BY id_rekening_simpanan
) 
SELECT a.nama, SUM(ts.banyak_transaksi) AS banyak_transaksi FROM filter ts
LEFT JOIN sbd.rekening_simpanan rs ON ts.id_rekening_simpanan = rs.id_rekening_simpanan
LEFT JOIN sbd.anggota a ON rs.id_anggota = a.id_anggota
GROUP BY a.id_anggota, a.nama 
ORDER BY a.id_anggota

-- 3. Join untuk melihat anggota yang mengajukam pinjaman
SELECT a.nama, p.pokok_pinjaman, p.tgl_pengajuan
FROM sbd.pinjaman p
LEFT JOIN sbd.anggota a ON p.id_anggota = a.id_anggota 

-- 4. GROUP BY untuk mengelompokkan berapa banyak transaksi yang dilakukan dalam jenis tarik dan setor
SELECT jenis_trx AS jenis_transaksi, COUNT(id_transaksi_simpanan) AS banyak_transaksi
FROM transaksi_simpanan
GROUP BY jenis_trx 

-- 5. MIN & subquery untuk mencari anggota yang daftar paling lama
SELECT nama, tgl_gabung
FROM sbd.anggota
WHERE tgl_gabung = (SELECT MIN(tgl_gabung) FROM sbd.anggota)

-- 6. MIN MAX untuk melihat transaksi terbesar dan terkecil untuk jenis tarik dan setor
SELECT jenis_trx, MIN(jumlah) AS paling_sedikit, MAX(jumlah) AS paling_banyak
FROM sbd.transaksi_simpanan
GROUP BY jenis_trx

-- 7. CTE untuk melihat sudah berapa banyak transaksi petugas tagani
WITH trx_petugas as (
    SELECT id_pengguna, COUNT(id_transaksi_simpanan) banyak_transaksi
    FROM sbd.transaksi_simpanan
    GROUP BY id_pengguna
)
SELECT p.nama, p.role, banyak_transaksi
FROM trx_petugas tp 
LEFT JOIN sbd.pengguna p ON tp.id_pengguna = p.id_pengguna

-- 8. JOIN digunakan untuk melihat jumlah setor pada tiap anggota
SELECT a.nama, SUM(ts.jumlah) AS jumlah_setor
FROM sbd.transaksi_simpanan ts
LEFT JOIN sbd.rekening_simpanan rs ON ts.id_rekening_simpanan = rs.id_rekening_simpanan
LEFT JOIN sbd.anggota a ON rs.id_anggota = a.id_anggota
WHERE ts.jenis_trx = 'SETOR'
GROUP BY a.id_anggota

-- 9. JOIN untuk melihat banyak transaksi untuk tiap tipe kas
SELECT ka.nama_akun, COUNT(ts.id_transaksi_simpanan) AS banyak_transaksi
FROM sbd.transaksi_simpanan ts
LEFT JOIN sbd.kas_akun ka ON ts.id_kas = ka.id_kas
GROUP BY ka.id_kas  

-- 10. JOIN untuk melihat setiap pemilik dari rekening simpanan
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

-- Window Function
-- 1. Menggunakan OVER untuk menampilkan transaksi yang dilakukan serta saldo terbaru setelah transaksi dilakukan
SELECT id_transaksi_simpanan, id_rekening_simpanan, tanggal_trx, jenis_trx, jumlah, SUM (
    CASE 
        WHEN jenis_trx = 'SETOR' THEN jumlah
        WHEN jenis_trx = 'TARIK' THEN -jumlah  
        ELSE  0
    END
) OVER (
    PARTITION BY id_rekening_simpanan
    ORDER BY tanggal_trx ASC, id_transaksi_simpanan ASC
) AS saldo_terbaru
FROM sbd.transaksi_simpanan

-- 2. OVER digunakan untuk menampilkan rata - rata dari transaksi yang dilakukan pada tiap rekening sambil menampilkan banyak yang disetor
SELECT id_rekening_simpanan, jumlah, AVG(jumlah) OVER(PARTITION BY id_rekening_simpanan) rata_setor
FROM sbd.transaksi_simpanan 
WHERE jenis_trx = 'SETOR'
ORDER BY id_rekening_simpanan

-- 3. Menggunakan RANK() untuk mengurutkan transaksi yang paling besar pada rentang tanggal tertentu
SELECT id_transaksi_simpanan, id_rekening_simpanan, tanggal_trx, jumlah, RANK() OVER(ORDER BY jumlah DESC) peringkat
FROM sbd.transaksi_simpanan 
WHERE tanggal_trx <= '2026-02-10' 
ORDER BY tanggal_trx, id_rekening_simpanan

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

-- ------------------------------------------------------------
-- Identifikasi Slow Query & Performance Baseline (schema: sbd)
-- ------------------------------------------------------------

-- 1. Cek statistik akses tabel dari pg_stat_user_tables
SELECT 
    relname AS nama_tabel,
    seq_scan,
    seq_tup_read,
    idx_scan,
    idx_tup_fetch,
    n_live_tup AS estimasi_baris
FROM pg_stat_user_tables
WHERE schemaname = 'sbd'
ORDER BY seq_tup_read DESC;

-- 2. Slow Query #1: Agregasi transaksi simpanan per anggota dengan filter tanggal & jenis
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

/*
Alasan slow query #1:
- Dari pg_stat_user_tables, tabel sbd.transaksi_simpanan punya jumlah baris
  (n_live_tup) dan seq_tup_read paling besar dibanding tabel lain (5.000+ baris).
- Query ini melakukan filter rentang tanggal dan jenis_trx = 'SETOR', lalu JOIN
  ke rekening_simpanan, agregasi GROUP BY (COUNT, SUM), dan pengurutan ORDER BY.
- Tanpa index komposit pada (jenis_trx, tanggal_trx, id_rekening_simpanan),
  PostgreSQL harus melakukan Seq Scan (membaca semua baris satu per satu) sebelum
  memfilter dan mengelompokkan data.
*/

-- 3. Slow Query #2: Join 4 tabel untuk riwayat mutasi lengkap per anggota
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    a.no_anggota,
    a.nama,
    js.nama_simpanan,
    ts.jenis_trx,
    ts.jumlah,
    ts.tanggal_trx
FROM sbd.transaksi_simpanan ts
JOIN sbd.rekening_simpanan rs ON ts.id_rekening_simpanan = rs.id_rekening_simpanan
JOIN sbd.anggota a ON rs.id_anggota = a.id_anggota
JOIN sbd.jenis_simpanan js ON rs.id_jenis_simpanan = js.id_jenis_simpanan
WHERE ts.tanggal_trx >= '2026-01-01'
ORDER BY ts.tanggal_trx DESC, ts.jumlah DESC;

/*
Alasan slow query #2:
- Menggabungkan 4 tabel sekaligus dari tabel terbesar (transaksi_simpanan)
  tanpa batas LIMIT, sehingga seluruh 5.000+ baris harus diproses.
- Filter tanggal >= '2026-01-01' mencakup hampir semua data, sehingga optimizer
  cenderung tetap memilih Seq Scan daripada index scan.
- Ada pengurutan ganda (ORDER BY tanggal_trx DESC, jumlah DESC) pada hasil join
  yang membutuhkan proses Sort tambahan sebelum hasil ditampilkan.
*/