CREATE SCHEMA sbd;

-- 1. Tabel Anggota
CREATE TABLE IF NOT EXISTS sbd.anggota (
    id_anggota BIGINT PRIMARY KEY,
    no_anggota VARCHAR(30) NOT NULL UNIQUE,
    nama VARCHAR(120) NOT NULL,
    nik VARCHAR(20) NOT NULL UNIQUE,
    alamat TEXT,
    no_hp VARCHAR(20),
    status_anggota VARCHAR(20) NOT NULL DEFAULT 'AKTIF' CHECK (status_anggota IN ('AKTIF', 'NONAKTIF', 'KELUAR')),
    tgl_gabung DATE NOT NULL
);

-- 2. Tabel Pengguna (Petugas/Admin)
CREATE TABLE IF NOT EXISTS sbd.pengguna (
    id_pengguna BIGINT PRIMARY KEY,
    nama VARCHAR(120) NOT NULL,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(30) NOT NULL CHECK (role IN ('ADMIN', 'PENGURUS', 'KASIR')),
    aktif BOOLEAN NOT NULL DEFAULT TRUE
);

-- 3. Tabel Kas Akun
CREATE TABLE IF NOT EXISTS sbd.kas_akun (
    id_kas BIGINT PRIMARY KEY,
    nama_akun VARCHAR(100) NOT NULL UNIQUE, 
    jenis_kas VARCHAR(20) NOT NULL CHECK (jenis_kas IN ('TUNAI', 'BANK')),
    saldo_awal NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(saldo_awal >= 0),
    saldo_berjalan NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(saldo_berjalan >= 0)
);

-- 4. Tabel Master Jenis Simpanan
CREATE TABLE IF NOT EXISTS sbd.jenis_simpanan (
    id_jenis_simpanan BIGINT PRIMARY KEY,
    kode_simpanan VARCHAR(20) NOT NULL UNIQUE,
    nama_simpanan VARCHAR(80) NOT NULL,
    wajib_rutin BOOLEAN NOT NULL DEFAULT FALSE,
    nominal_default NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(nominal_default >= 0),
    bisa_ditarik BOOLEAN NOT NULL DEFAULT TRUE
);

-- 5. Tabel Rekening Simpanan
CREATE TABLE IF NOT EXISTS sbd.rekening_simpanan (
    id_rekening_simpanan BIGINT PRIMARY KEY,
    id_anggota BIGINT NOT NULL REFERENCES sbd.anggota(id_anggota),
    id_jenis_simpanan BIGINT NOT NULL REFERENCES sbd.jenis_simpanan(id_jenis_simpanan),
    saldo NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK (saldo >= 0),
    tgl_buka DATE NOT NULL,
    CONSTRAINT uq_rek_anggota_jenis UNIQUE (id_anggota, id_jenis_simpanan)
);

-- 6. Tabel Transaksi Simpanan
CREATE TABLE IF NOT EXISTS sbd.transaksi_simpanan (
    id_transaksi_simpanan BIGINT PRIMARY KEY,
    id_rekening_simpanan BIGINT NOT NULL REFERENCES sbd.rekening_simpanan(id_rekening_simpanan),
    id_kas BIGINT NOT NULL REFERENCES sbd.kas_akun(id_kas),
    id_pengguna BIGINT NOT NULL REFERENCES sbd.pengguna(id_pengguna),
    jenis_trx VARCHAR(10) NOT NULL CHECK (jenis_trx IN ('SETOR', 'TARIK')),
    jumlah NUMERIC(15,2) NOT NULL CHECK (jumlah > 0),
    tanggal_trx DATE NOT NULL,
    keterangan TEXT
);

-- 7. Tabel Pinjaman
CREATE TABLE IF NOT EXISTS sbd.pinjaman (
    id_pinjaman BIGINT PRIMARY KEY,
    id_anggota BIGINT NOT NULL REFERENCES sbd.anggota(id_anggota),
    id_kas BIGINT NULL REFERENCES sbd.kas_akun(id_kas),
    id_pengguna BIGINT NOT NULL REFERENCES sbd.pengguna(id_pengguna),
    pokok_pinjaman NUMERIC(15,2) NOT NULL CHECK(pokok_pinjaman > 0),
    bunga_persen NUMERIC(5,2) NOT NULL CHECK(bunga_persen >= 0),
    tenor_bulan INT NOT NULL CHECK(tenor_bulan > 0),
    sisa_pokok NUMERIC(15,2) NOT NULL CHECK(sisa_pokok >= 0),
    tgl_pengajuan DATE NOT NULL,
    tgl_cair DATE NULL,
    status_pinjaman VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status_pinjaman IN ('PENDING', 'DISETUJUI', 'DITOLAK', 'LUNAS')),
    CONSTRAINT chk_pinjaman_pokok CHECK (sisa_pokok <= pokok_pinjaman)
);

-- 8. Tabel Jadwal Angsuran
CREATE TABLE IF NOT EXISTS sbd.jadwal_angsuran (
    id_jadwal BIGINT PRIMARY KEY,
    id_pinjaman BIGINT NOT NULL REFERENCES sbd.pinjaman(id_pinjaman),
    angsuran_ke INT NOT NULL CHECK (angsuran_ke > 0),
    jatuh_tempo DATE NOT NULL,
    tagihan_pokok NUMERIC(15,2) NOT NULL CHECK(tagihan_pokok >= 0),
    tagihan_bunga NUMERIC(15,2) NOT NULL CHECK(tagihan_bunga >= 0),
    status_bayar VARCHAR(20) NOT NULL DEFAULT 'BELUM_BAYAR' CHECK (status_bayar IN ('BELUM_BAYAR', 'SEBAGIAN', 'LUNAS')),
    CONSTRAINT uq_jadwal_pinjaman_ke UNIQUE (id_pinjaman, angsuran_ke)
);

-- 9. Tabel Pembayaran Angsuran
CREATE TABLE IF NOT EXISTS sbd.pembayaran_angsuran (
    id_pembayaran BIGINT PRIMARY KEY,
    id_jadwal BIGINT NOT NULL REFERENCES sbd.jadwal_angsuran(id_jadwal),
    id_pinjaman BIGINT NOT NULL REFERENCES sbd.pinjaman(id_pinjaman),
    id_kas BIGINT NOT NULL REFERENCES sbd.kas_akun(id_kas),
    id_pengguna BIGINT NOT NULL REFERENCES sbd.pengguna(id_pengguna),
    tgl_bayar DATE NOT NULL,
    bayar_pokok NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(bayar_pokok >= 0),
    bayar_bunga NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(bayar_bunga >= 0),
    denda NUMERIC(15,2) NOT NULL DEFAULT 0.00 CHECK(denda >= 0),
    CONSTRAINT chk_bayar_nominal CHECK ((bayar_pokok + bayar_bunga + denda) > 0)
);