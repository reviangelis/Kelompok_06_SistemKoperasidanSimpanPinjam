-- Menambahkan kolom email unik pada tabel sbd.anggota
ALTER TABLE sbd.anggota
ADD COLUMN IF NOT EXISTS email VARCHAR(100) UNIQUE;