-- Membatalkan penambahan kolom email pada tabel sbd.anggota
ALTER TABLE sbd.anggota
DROP COLUMN IF EXISTS email;