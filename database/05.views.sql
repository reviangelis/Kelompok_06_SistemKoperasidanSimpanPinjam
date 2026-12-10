-- File: database/05.views.sql
-- Deskripsi: View pelaporan simpanan, pinjaman, dan tagihan angsuran pada schema sbd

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