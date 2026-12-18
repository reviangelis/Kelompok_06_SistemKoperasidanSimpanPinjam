-- Menambahkan kolom keterangan dengan nilai default pada tabel sbd.pinjaman
ALTER TABLE sbd.pinjaman
ADD COLUMN IF NOT EXISTS keterangan TEXT DEFAULT 'Tidak ada catatan';