-- File: database/03_seed.sql
-- Deskripsi: Data awal dan data sintetis baseline untuk schema sbd

-- Seed Master Anggota
INSERT INTO sbd.anggota (id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung) VALUES
(1, 'KOP-001', 'Budi Santoso', '1272011001900001', 'Jl. Merdeka No. 12', '081234567801', 'AKTIF', '2026-01-05'),
(2, 'KOP-002', 'Siti Aminah',  '1272025505920002', 'Jl. Sudirman No. 45','081234567802', 'AKTIF', '2026-01-10'),
(3, 'KOP-003', 'Andi Wijaya',  '1272031208880003', 'Jl. Melati No. 8',   '081234567803', 'NONAKTIF', '2025-06-15')
ON CONFLICT (id_anggota) DO NOTHING;

-- Seed Pengguna / Petugas Koperasi
INSERT INTO sbd.pengguna (id_pengguna, nama, username, password_hash, role, aktif) VALUES
(1, 'Rina Kartika',   'rina_admin',   '$2y$10$dummyhashadmin001',    'ADMIN',    TRUE),
(2, 'Dedi Pratama',   'dedi_kasir',   '$2y$10$dummyhashkasir002',    'KASIR',    TRUE),
(3, 'Hendra Saputra', 'hendra_ketua', '$2y$10$dummyhashpengurus003', 'PENGURUS', TRUE)
ON CONFLICT (id_pengguna) DO NOTHING;

-- Seed Kas Akun
INSERT INTO sbd.kas_akun (id_kas, nama_akun, jenis_kas, saldo_awal, saldo_berjalan) VALUES
(1, 'Kas Tunai Kantor',  'TUNAI', 10000000.00, 11250000.00),
(2, 'Bank BRI Koperasi', 'BANK',  50000000.00, 48030000.00)
ON CONFLICT (id_kas) DO NOTHING;

-- Seed Jenis Simpanan
INSERT INTO sbd.jenis_simpanan (id_jenis_simpanan, kode_simpanan, nama_simpanan, wajib_rutin, nominal_default, bisa_ditarik) VALUES
(1, 'SP', 'Simpanan Pokok',    FALSE, 500000.00, FALSE),
(2, 'SW', 'Simpanan Wajib',    TRUE,  100000.00, FALSE),
(3, 'SS', 'Simpanan Sukarela', FALSE,      0.00, TRUE)
ON CONFLICT (id_jenis_simpanan) DO NOTHING;

-- Seed Rekening Simpanan
INSERT INTO sbd.rekening_simpanan (id_rekening_simpanan, id_anggota, id_jenis_simpanan, saldo, tgl_buka) VALUES
(1, 1, 1, 500000.00, '2026-01-05'),
(2, 1, 2, 200000.00, '2026-01-05'),
(3, 2, 1, 500000.00, '2026-01-10'),
(4, 2, 3, 300000.00, '2026-01-10')
ON CONFLICT (id_rekening_simpanan) DO NOTHING;

-- Seed Transaksi Simpanan
INSERT INTO sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx, keterangan) VALUES
(1, 1, 1, 2, 'SETOR', 500000.00, '2026-01-05', 'Setor simpanan pokok Budi'),
(2, 2, 1, 2, 'SETOR', 100000.00, '2026-01-05', 'Simpanan wajib Jan 2026'),
(3, 2, 1, 2, 'SETOR', 100000.00, '2026-02-05', 'Simpanan wajib Feb 2026'),
(4, 3, 1, 2, 'SETOR', 500000.00, '2026-01-10', 'Setor simpanan pokok Siti'),
(5, 4, 1, 2, 'SETOR', 500000.00, '2026-01-15', 'Setor sukarela Siti'),
(6, 4, 1, 2, 'TARIK', 200000.00, '2026-02-10', 'Tarik tunai sukarela Siti')
ON CONFLICT (id_transaksi_simpanan) DO NOTHING;

-- Seed Pinjaman
INSERT INTO sbd.pinjaman (
    id_pinjaman, id_anggota, id_kas, id_pengguna, pokok_pinjaman, bunga_persen, 
    tenor_bulan, sisa_pokok, tgl_pengajuan, tgl_cair, status_pinjaman
) VALUES
(1, 1, 2, 3, 3000000.00, 1.00, 3, 2000000.00, '2026-01-20', '2026-01-22', 'DISETUJUI'),
(2, 2, NULL, 3, 5000000.00, 1.00, 6, 5000000.00, '2026-02-25', NULL, 'PENDING')
ON CONFLICT (id_pinjaman) DO NOTHING;

-- Seed Jadwal Angsuran
INSERT INTO sbd.jadwal_angsuran (id_jadwal, id_pinjaman, angsuran_ke, jatuh_tempo, tagihan_pokok, tagihan_bunga, status_bayar) VALUES
(1, 1, 1, '2026-02-22', 1000000.00, 30000.00, 'LUNAS'),
(2, 1, 2, '2026-03-22', 1000000.00, 30000.00, 'BELUM_BAYAR'),
(3, 1, 3, '2026-04-22', 1000000.00, 30000.00, 'BELUM_BAYAR')
ON CONFLICT (id_jadwal) DO NOTHING;

-- Seed Pembayaran Angsuran
INSERT INTO sbd.pembayaran_angsuran (id_pembayaran, id_jadwal, id_pinjaman, id_kas, id_pengguna, tgl_bayar, bayar_pokok, bayar_bunga, denda) VALUES
(1, 1, 1, 2, 2, '2026-02-20', 1000000.00, 30000.00, 0.00)
ON CONFLICT (id_pembayaran) DO NOTHING;

-- Data Sintetis Tambahan untuk Baseline Kinerja (5.000 baris)
INSERT INTO sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx, keterangan)
SELECT
    g AS id_transaksi_simpanan,
    (g % 4) + 1 AS id_rekening_simpanan,
    (g % 2) + 1 AS id_kas,
    2 AS id_pengguna,
    CASE WHEN g % 5 = 0 THEN 'TARIK' ELSE 'SETOR' END AS jenis_trx,
    ((g % 10) + 1) * 50000.00 AS jumlah,
    DATE '2026-01-01' + (g % 330) AS tanggal_trx,
    'Mutasi historis sintetis #' || g
FROM generate_series(100, 5099) AS g
ON CONFLICT (id_transaksi_simpanan) DO NOTHING;