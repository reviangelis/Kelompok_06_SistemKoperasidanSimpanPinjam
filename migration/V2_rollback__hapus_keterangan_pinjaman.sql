-- Membatalkan penambahan kolom keterangan pada tabel sbd.pinjaman
ALTER TABLE sbd.pinjaman
DROP COLUMN IF EXISTS keterangan;