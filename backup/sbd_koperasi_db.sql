--
-- PostgreSQL database dump
--

\restrict ZVtyfNaTGoAdCD2JEpXuahmsNlqDPKaXYfy1k1iBsXBkw6uXsvLwEiTAZGSkec3

-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: sbd; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA sbd;


--
-- Name: fn_audit_log(); Type: FUNCTION; Schema: sbd; Owner: -
--

CREATE FUNCTION sbd.fn_audit_log() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO sbd.audit_log (
            schema_nama, table_nama, operation, changed_by, changed_at, old_data, new_data
        )
        VALUES (
            TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP, CURRENT_USER, NOW(), NULL, to_jsonb(NEW)
        );
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO sbd.audit_log (
            schema_nama, table_nama, operation, changed_by, changed_at, old_data, new_data
        )
        VALUES (
            TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP, CURRENT_USER, NOW(), to_jsonb(OLD), to_jsonb(NEW)
        );
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO sbd.audit_log (
            schema_nama, table_nama, operation, changed_by, changed_at, old_data, new_data
        )
        VALUES (
            TG_TABLE_SCHEMA, TG_TABLE_NAME, TG_OP, CURRENT_USER, NOW(), to_jsonb(OLD), NULL
        );
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: anggota; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.anggota (
    id_anggota bigint NOT NULL,
    no_anggota character varying(30) NOT NULL,
    nama character varying(120) NOT NULL,
    nik character varying(20) NOT NULL,
    alamat text,
    no_hp character varying(20),
    status_anggota character varying(20) DEFAULT 'AKTIF'::character varying NOT NULL,
    tgl_gabung date NOT NULL,
    CONSTRAINT anggota_status_anggota_check CHECK (((status_anggota)::text = ANY ((ARRAY['AKTIF'::character varying, 'NONAKTIF'::character varying, 'KELUAR'::character varying])::text[])))
);


--
-- Name: audit_log; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.audit_log (
    id_audit bigint NOT NULL,
    schema_nama character varying(64) NOT NULL,
    table_nama character varying(64) NOT NULL,
    operation character varying(10) NOT NULL,
    changed_by text DEFAULT CURRENT_USER NOT NULL,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    old_data jsonb,
    new_data jsonb,
    CONSTRAINT audit_log_operation_check CHECK (((operation)::text = ANY ((ARRAY['INSERT'::character varying, 'UPDATE'::character varying, 'DELETE'::character varying])::text[])))
);


--
-- Name: audit_log_id_audit_seq; Type: SEQUENCE; Schema: sbd; Owner: -
--

CREATE SEQUENCE sbd.audit_log_id_audit_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_log_id_audit_seq; Type: SEQUENCE OWNED BY; Schema: sbd; Owner: -
--

ALTER SEQUENCE sbd.audit_log_id_audit_seq OWNED BY sbd.audit_log.id_audit;


--
-- Name: jadwal_angsuran; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.jadwal_angsuran (
    id_jadwal bigint NOT NULL,
    id_pinjaman bigint NOT NULL,
    angsuran_ke integer NOT NULL,
    jatuh_tempo date NOT NULL,
    tagihan_pokok numeric(15,2) NOT NULL,
    tagihan_bunga numeric(15,2) NOT NULL,
    status_bayar character varying(20) DEFAULT 'BELUM_BAYAR'::character varying NOT NULL,
    CONSTRAINT jadwal_angsuran_angsuran_ke_check CHECK ((angsuran_ke > 0)),
    CONSTRAINT jadwal_angsuran_status_bayar_check CHECK (((status_bayar)::text = ANY ((ARRAY['BELUM_BAYAR'::character varying, 'SEBAGIAN'::character varying, 'LUNAS'::character varying])::text[]))),
    CONSTRAINT jadwal_angsuran_tagihan_bunga_check CHECK ((tagihan_bunga >= (0)::numeric)),
    CONSTRAINT jadwal_angsuran_tagihan_pokok_check CHECK ((tagihan_pokok >= (0)::numeric))
);


--
-- Name: jenis_simpanan; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.jenis_simpanan (
    id_jenis_simpanan bigint NOT NULL,
    kode_simpanan character varying(20) NOT NULL,
    nama_simpanan character varying(80) NOT NULL,
    wajib_rutin boolean DEFAULT false NOT NULL,
    nominal_default numeric(15,2) DEFAULT 0.00 NOT NULL,
    bisa_ditarik boolean DEFAULT true NOT NULL,
    CONSTRAINT jenis_simpanan_nominal_default_check CHECK ((nominal_default >= (0)::numeric))
);


--
-- Name: kas_akun; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.kas_akun (
    id_kas bigint NOT NULL,
    nama_akun character varying(100) NOT NULL,
    jenis_kas character varying(20) NOT NULL,
    saldo_awal numeric(15,2) DEFAULT 0.00 NOT NULL,
    saldo_berjalan numeric(15,2) DEFAULT 0.00 NOT NULL,
    CONSTRAINT kas_akun_jenis_kas_check CHECK (((jenis_kas)::text = ANY ((ARRAY['TUNAI'::character varying, 'BANK'::character varying])::text[]))),
    CONSTRAINT kas_akun_saldo_awal_check CHECK ((saldo_awal >= (0)::numeric)),
    CONSTRAINT kas_akun_saldo_berjalan_check CHECK ((saldo_berjalan >= (0)::numeric))
);


--
-- Name: pinjaman; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.pinjaman (
    id_pinjaman bigint NOT NULL,
    id_anggota bigint NOT NULL,
    id_kas bigint,
    id_pengguna bigint NOT NULL,
    pokok_pinjaman numeric(15,2) NOT NULL,
    bunga_persen numeric(5,2) NOT NULL,
    tenor_bulan integer NOT NULL,
    sisa_pokok numeric(15,2) NOT NULL,
    tgl_pengajuan date NOT NULL,
    tgl_cair date,
    status_pinjaman character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    CONSTRAINT chk_pinjaman_pokok CHECK ((sisa_pokok <= pokok_pinjaman)),
    CONSTRAINT pinjaman_bunga_persen_check CHECK ((bunga_persen >= (0)::numeric)),
    CONSTRAINT pinjaman_pokok_pinjaman_check CHECK ((pokok_pinjaman > (0)::numeric)),
    CONSTRAINT pinjaman_sisa_pokok_check CHECK ((sisa_pokok >= (0)::numeric)),
    CONSTRAINT pinjaman_status_pinjaman_check CHECK (((status_pinjaman)::text = ANY ((ARRAY['PENDING'::character varying, 'DISETUJUI'::character varying, 'DITOLAK'::character varying, 'LUNAS'::character varying])::text[]))),
    CONSTRAINT pinjaman_tenor_bulan_check CHECK ((tenor_bulan > 0))
);


--
-- Name: mv_jadwal_pinjaman; Type: MATERIALIZED VIEW; Schema: sbd; Owner: -
--

CREATE MATERIALIZED VIEW sbd.mv_jadwal_pinjaman AS
 SELECT a.id_anggota,
    a.nama,
    ja.jatuh_tempo,
    ja.tagihan_pokok,
    ja.tagihan_bunga
   FROM ((sbd.jadwal_angsuran ja
     LEFT JOIN sbd.pinjaman p ON ((ja.id_pinjaman = p.id_pinjaman)))
     LEFT JOIN sbd.anggota a ON ((p.id_anggota = a.id_anggota)))
  WHERE ((ja.status_bayar)::text = 'BELUM_BAYAR'::text)
  WITH NO DATA;


--
-- Name: pembayaran_angsuran; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.pembayaran_angsuran (
    id_pembayaran bigint NOT NULL,
    id_jadwal bigint NOT NULL,
    id_pinjaman bigint NOT NULL,
    id_kas bigint NOT NULL,
    id_pengguna bigint NOT NULL,
    tgl_bayar date NOT NULL,
    bayar_pokok numeric(15,2) DEFAULT 0.00 NOT NULL,
    bayar_bunga numeric(15,2) DEFAULT 0.00 NOT NULL,
    denda numeric(15,2) DEFAULT 0.00 NOT NULL,
    CONSTRAINT chk_bayar_nominal CHECK ((((bayar_pokok + bayar_bunga) + denda) > (0)::numeric)),
    CONSTRAINT pembayaran_angsuran_bayar_bunga_check CHECK ((bayar_bunga >= (0)::numeric)),
    CONSTRAINT pembayaran_angsuran_bayar_pokok_check CHECK ((bayar_pokok >= (0)::numeric)),
    CONSTRAINT pembayaran_angsuran_denda_check CHECK ((denda >= (0)::numeric))
);


--
-- Name: pengguna; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.pengguna (
    id_pengguna bigint NOT NULL,
    nama character varying(120) NOT NULL,
    username character varying(50) NOT NULL,
    password_hash character varying(255) NOT NULL,
    role character varying(30) NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    CONSTRAINT pengguna_role_check CHECK (((role)::text = ANY ((ARRAY['ADMIN'::character varying, 'PENGURUS'::character varying, 'KASIR'::character varying])::text[])))
);


--
-- Name: rekening_simpanan; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.rekening_simpanan (
    id_rekening_simpanan bigint NOT NULL,
    id_anggota bigint NOT NULL,
    id_jenis_simpanan bigint NOT NULL,
    saldo numeric(15,2) DEFAULT 0.00 NOT NULL,
    tgl_buka date NOT NULL,
    CONSTRAINT rekening_simpanan_saldo_check CHECK ((saldo >= (0)::numeric))
);


--
-- Name: staging_anggota; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.staging_anggota (
    id_anggota bigint,
    no_anggota character varying(30),
    nama character varying(120),
    nik character varying(20),
    alamat text,
    no_hp character varying(20),
    status_anggota character varying(20),
    tgl_gabung date
);


--
-- Name: transaksi_simpanan; Type: TABLE; Schema: sbd; Owner: -
--

CREATE TABLE sbd.transaksi_simpanan (
    id_transaksi_simpanan bigint NOT NULL,
    id_rekening_simpanan bigint NOT NULL,
    id_kas bigint NOT NULL,
    id_pengguna bigint NOT NULL,
    jenis_trx character varying(10) NOT NULL,
    jumlah numeric(15,2) NOT NULL,
    tanggal_trx date NOT NULL,
    keterangan text,
    CONSTRAINT transaksi_simpanan_jenis_trx_check CHECK (((jenis_trx)::text = ANY ((ARRAY['SETOR'::character varying, 'TARIK'::character varying])::text[]))),
    CONSTRAINT transaksi_simpanan_jumlah_check CHECK ((jumlah > (0)::numeric))
);


--
-- Name: v_monitoring_pinjaman; Type: VIEW; Schema: sbd; Owner: -
--

CREATE VIEW sbd.v_monitoring_pinjaman AS
 SELECT p.id_pinjaman,
    a.no_anggota,
    a.nama AS nama_peminjam,
    p.pokok_pinjaman,
    p.bunga_persen,
    p.tenor_bulan,
    p.sisa_pokok,
    p.tgl_cair,
    p.status_pinjaman,
    count(ja.id_jadwal) FILTER (WHERE ((ja.status_bayar)::text <> 'LUNAS'::text)) AS sisa_angsuran_bulan,
    COALESCE(sum((ja.tagihan_pokok + ja.tagihan_bunga)) FILTER (WHERE ((ja.status_bayar)::text <> 'LUNAS'::text)), 0.00) AS total_sisa_tagihan
   FROM ((sbd.pinjaman p
     JOIN sbd.anggota a ON ((p.id_anggota = a.id_anggota)))
     LEFT JOIN sbd.jadwal_angsuran ja ON ((p.id_pinjaman = ja.id_pinjaman)))
  WHERE ((p.status_pinjaman)::text = 'DISETUJUI'::text)
  GROUP BY p.id_pinjaman, a.no_anggota, a.nama, p.pokok_pinjaman, p.bunga_persen, p.tenor_bulan, p.sisa_pokok, p.tgl_cair, p.status_pinjaman;


--
-- Name: v_rekap_simpanan_anggota; Type: VIEW; Schema: sbd; Owner: -
--

CREATE VIEW sbd.v_rekap_simpanan_anggota AS
 SELECT a.id_anggota,
    a.no_anggota,
    a.nama AS nama_anggota,
    a.status_anggota,
    count(rs.id_rekening_simpanan) AS jumlah_rekening,
    COALESCE(sum(rs.saldo), 0.00) AS total_saldo_simpanan
   FROM (sbd.anggota a
     LEFT JOIN sbd.rekening_simpanan rs ON ((a.id_anggota = rs.id_anggota)))
  WHERE ((a.status_anggota)::text = 'AKTIF'::text)
  GROUP BY a.id_anggota, a.no_anggota, a.nama, a.status_anggota;


--
-- Name: v_tagihan_angsuran_berjalan; Type: VIEW; Schema: sbd; Owner: -
--

CREATE VIEW sbd.v_tagihan_angsuran_berjalan AS
 SELECT ja.id_jadwal,
    p.id_pinjaman,
    a.no_anggota,
    a.nama AS nama_anggota,
    ja.angsuran_ke,
    ja.jatuh_tempo,
    ja.tagihan_pokok,
    ja.tagihan_bunga,
    (ja.tagihan_pokok + ja.tagihan_bunga) AS total_tagihan,
    ja.status_bayar
   FROM ((sbd.jadwal_angsuran ja
     JOIN sbd.pinjaman p ON ((ja.id_pinjaman = p.id_pinjaman)))
     JOIN sbd.anggota a ON ((p.id_anggota = a.id_anggota)))
  WHERE ((ja.status_bayar)::text = ANY ((ARRAY['BELUM_BAYAR'::character varying, 'SEBAGIAN'::character varying])::text[]));


--
-- Name: audit_log id_audit; Type: DEFAULT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.audit_log ALTER COLUMN id_audit SET DEFAULT nextval('sbd.audit_log_id_audit_seq'::regclass);


--
-- Data for Name: anggota; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.anggota (id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung) FROM stdin;
1	KOP-001	Budi Santoso	1272011001900001	Jl. Merdeka No. 12	081234567801	AKTIF	2026-01-05
2	KOP-002	Siti Aminah	1272025505920002	Jl. Sudirman No. 45	081234567802	AKTIF	2026-01-10
3	KOP-003	Andi Wijaya	1272031208880003	Jl. Melati No. 8	081234567803	NONAKTIF	2025-06-15
\.


--
-- Data for Name: audit_log; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.audit_log (id_audit, schema_nama, table_nama, operation, changed_by, changed_at, old_data, new_data) FROM stdin;
\.


--
-- Data for Name: jadwal_angsuran; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.jadwal_angsuran (id_jadwal, id_pinjaman, angsuran_ke, jatuh_tempo, tagihan_pokok, tagihan_bunga, status_bayar) FROM stdin;
1	1	1	2026-02-22	1000000.00	30000.00	LUNAS
2	1	2	2026-03-22	1000000.00	30000.00	BELUM_BAYAR
3	1	3	2026-04-22	1000000.00	30000.00	BELUM_BAYAR
\.


--
-- Data for Name: jenis_simpanan; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.jenis_simpanan (id_jenis_simpanan, kode_simpanan, nama_simpanan, wajib_rutin, nominal_default, bisa_ditarik) FROM stdin;
1	SP	Simpanan Pokok	f	500000.00	f
2	SW	Simpanan Wajib	t	100000.00	f
3	SS	Simpanan Sukarela	f	0.00	t
\.


--
-- Data for Name: kas_akun; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.kas_akun (id_kas, nama_akun, jenis_kas, saldo_awal, saldo_berjalan) FROM stdin;
1	Kas Tunai Kantor	TUNAI	10000000.00	11250000.00
2	Bank BRI Koperasi	BANK	50000000.00	48030000.00
\.


--
-- Data for Name: pembayaran_angsuran; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.pembayaran_angsuran (id_pembayaran, id_jadwal, id_pinjaman, id_kas, id_pengguna, tgl_bayar, bayar_pokok, bayar_bunga, denda) FROM stdin;
1	1	1	2	2	2026-02-20	1000000.00	30000.00	0.00
\.


--
-- Data for Name: pengguna; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.pengguna (id_pengguna, nama, username, password_hash, role, aktif) FROM stdin;
1	Rina Kartika	rina_admin	$2y$10$dummyhashadmin001	ADMIN	t
2	Dedi Pratama	dedi_kasir	$2y$10$dummyhashkasir002	KASIR	t
3	Hendra Saputra	hendra_ketua	$2y$10$dummyhashpengurus003	PENGURUS	t
\.


--
-- Data for Name: pinjaman; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.pinjaman (id_pinjaman, id_anggota, id_kas, id_pengguna, pokok_pinjaman, bunga_persen, tenor_bulan, sisa_pokok, tgl_pengajuan, tgl_cair, status_pinjaman) FROM stdin;
1	1	2	3	3000000.00	1.00	3	2000000.00	2026-01-20	2026-01-22	DISETUJUI
2	2	\N	3	5000000.00	1.00	6	5000000.00	2026-02-25	\N	PENDING
\.


--
-- Data for Name: rekening_simpanan; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.rekening_simpanan (id_rekening_simpanan, id_anggota, id_jenis_simpanan, saldo, tgl_buka) FROM stdin;
1	1	1	500000.00	2026-01-05
2	1	2	200000.00	2026-01-05
3	2	1	500000.00	2026-01-10
4	2	3	300000.00	2026-01-10
\.


--
-- Data for Name: staging_anggota; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.staging_anggota (id_anggota, no_anggota, nama, nik, alamat, no_hp, status_anggota, tgl_gabung) FROM stdin;
1	KOP-001	Siti Santoso	1272011001900001	Jl. Merdeka No. 12	081234567809	AKTIF	2026-01-05
2	KOP-002	Lastri Aminah	1272025505920002	Jl. Sudirman No. 45	081234567812	AKTIF	2026-01-10
3	KOP-003	Asri Wijaya	1272031208880003	Jl. Melati No. 8	081234567815	AKTIF	2025-06-15
\.


--
-- Data for Name: transaksi_simpanan; Type: TABLE DATA; Schema: sbd; Owner: -
--

COPY sbd.transaksi_simpanan (id_transaksi_simpanan, id_rekening_simpanan, id_kas, id_pengguna, jenis_trx, jumlah, tanggal_trx, keterangan) FROM stdin;
1	1	1	2	SETOR	500000.00	2026-01-05	Setor simpanan pokok Budi
2	2	1	2	SETOR	100000.00	2026-01-05	Simpanan wajib Jan 2026
3	2	1	2	SETOR	100000.00	2026-02-05	Simpanan wajib Feb 2026
4	3	1	2	SETOR	500000.00	2026-01-10	Setor simpanan pokok Siti
5	4	1	2	SETOR	500000.00	2026-01-15	Setor sukarela Siti
6	4	1	2	TARIK	200000.00	2026-02-10	Tarik tunai sukarela Siti
100	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #100
101	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #101
102	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #102
103	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #103
104	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #104
105	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #105
106	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #106
107	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #107
108	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #108
109	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #109
110	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #110
111	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #111
112	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #112
113	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #113
114	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #114
115	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #115
116	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #116
117	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #117
118	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #118
119	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #119
120	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #120
121	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #121
122	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #122
123	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #123
124	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #124
125	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #125
126	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #126
127	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #127
128	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #128
129	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #129
130	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #130
131	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #131
132	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #132
133	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #133
134	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #134
135	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #135
136	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #136
137	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #137
138	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #138
139	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #139
140	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #140
141	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #141
142	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #142
143	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #143
144	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #144
145	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #145
146	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #146
147	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #147
148	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #148
149	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #149
150	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #150
151	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #151
152	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #152
153	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #153
154	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #154
155	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #155
156	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #156
157	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #157
158	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #158
159	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #159
160	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #160
161	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #161
162	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #162
163	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #163
164	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #164
165	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #165
166	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #166
167	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #167
168	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #168
169	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #169
170	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #170
171	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #171
172	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #172
173	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #173
174	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #174
175	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #175
176	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #176
177	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #177
178	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #178
179	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #179
180	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #180
181	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #181
182	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #182
183	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #183
184	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #184
185	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #185
186	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #186
187	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #187
188	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #188
189	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #189
190	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #190
191	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #191
192	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #192
193	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #193
194	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #194
195	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #195
196	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #196
197	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #197
198	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #198
199	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #199
200	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #200
201	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #201
202	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #202
203	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #203
204	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #204
205	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #205
206	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #206
207	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #207
208	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #208
209	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #209
210	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #210
211	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #211
212	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #212
213	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #213
214	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #214
215	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #215
216	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #216
217	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #217
218	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #218
219	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #219
220	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #220
221	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #221
222	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #222
223	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #223
224	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #224
225	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #225
226	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #226
227	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #227
228	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #228
229	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #229
230	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #230
231	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #231
232	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #232
233	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #233
234	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #234
235	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #235
236	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #236
237	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #237
238	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #238
239	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #239
240	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #240
241	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #241
242	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #242
243	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #243
244	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #244
245	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #245
246	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #246
247	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #247
248	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #248
249	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #249
250	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #250
251	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #251
252	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #252
253	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #253
254	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #254
255	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #255
256	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #256
257	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #257
258	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #258
259	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #259
260	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #260
261	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #261
262	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #262
263	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #263
264	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #264
265	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #265
266	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #266
267	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #267
268	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #268
269	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #269
270	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #270
271	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #271
272	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #272
273	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #273
274	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #274
275	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #275
276	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #276
277	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #277
278	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #278
279	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #279
280	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #280
281	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #281
282	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #282
283	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #283
284	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #284
285	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #285
286	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #286
287	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #287
288	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #288
289	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #289
290	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #290
291	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #291
292	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #292
293	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #293
294	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #294
295	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #295
296	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #296
297	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #297
298	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #298
299	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #299
300	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #300
301	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #301
302	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #302
303	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #303
304	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #304
305	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #305
306	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #306
307	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #307
308	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #308
309	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #309
310	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #310
311	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #311
312	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #312
313	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #313
314	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #314
315	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #315
316	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #316
317	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #317
318	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #318
319	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #319
320	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #320
321	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #321
322	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #322
323	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #323
324	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #324
325	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #325
326	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #326
327	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #327
328	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #328
329	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #329
330	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #330
331	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #331
332	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #332
333	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #333
334	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #334
335	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #335
336	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #336
337	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #337
338	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #338
339	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #339
340	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #340
341	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #341
342	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #342
343	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #343
344	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #344
345	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #345
346	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #346
347	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #347
348	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #348
349	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #349
350	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #350
351	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #351
352	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #352
353	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #353
354	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #354
355	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #355
356	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #356
357	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #357
358	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #358
359	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #359
360	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #360
361	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #361
362	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #362
363	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #363
364	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #364
365	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #365
366	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #366
367	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #367
368	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #368
369	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #369
370	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #370
371	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #371
372	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #372
373	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #373
374	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #374
375	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #375
376	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #376
377	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #377
378	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #378
379	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #379
380	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #380
381	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #381
382	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #382
383	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #383
384	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #384
385	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #385
386	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #386
387	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #387
388	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #388
389	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #389
390	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #390
391	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #391
392	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #392
393	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #393
394	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #394
395	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #395
396	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #396
397	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #397
398	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #398
399	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #399
400	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #400
401	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #401
402	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #402
403	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #403
404	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #404
405	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #405
406	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #406
407	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #407
408	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #408
409	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #409
410	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #410
411	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #411
412	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #412
413	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #413
414	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #414
415	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #415
416	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #416
417	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #417
418	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #418
419	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #419
420	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #420
421	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #421
422	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #422
423	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #423
424	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #424
425	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #425
426	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #426
427	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #427
428	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #428
429	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #429
430	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #430
431	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #431
432	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #432
433	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #433
434	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #434
435	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #435
436	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #436
437	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #437
438	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #438
439	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #439
440	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #440
441	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #441
442	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #442
443	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #443
444	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #444
445	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #445
446	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #446
447	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #447
448	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #448
449	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #449
450	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #450
451	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #451
452	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #452
453	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #453
454	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #454
455	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #455
456	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #456
457	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #457
458	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #458
459	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #459
460	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #460
461	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #461
462	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #462
463	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #463
464	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #464
465	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #465
466	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #466
467	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #467
468	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #468
469	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #469
470	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #470
471	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #471
472	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #472
473	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #473
474	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #474
475	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #475
476	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #476
477	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #477
478	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #478
479	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #479
480	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #480
481	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #481
482	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #482
483	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #483
484	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #484
485	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #485
486	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #486
487	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #487
488	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #488
489	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #489
490	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #490
491	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #491
492	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #492
493	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #493
494	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #494
495	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #495
496	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #496
497	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #497
498	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #498
499	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #499
500	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #500
501	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #501
502	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #502
503	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #503
504	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #504
505	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #505
506	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #506
507	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #507
508	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #508
509	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #509
510	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #510
511	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #511
512	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #512
513	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #513
514	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #514
515	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #515
516	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #516
517	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #517
518	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #518
519	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #519
520	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #520
521	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #521
522	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #522
523	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #523
524	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #524
525	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #525
526	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #526
527	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #527
528	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #528
529	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #529
530	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #530
531	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #531
532	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #532
533	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #533
534	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #534
535	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #535
536	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #536
537	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #537
538	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #538
539	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #539
540	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #540
541	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #541
542	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #542
543	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #543
544	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #544
545	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #545
546	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #546
547	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #547
548	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #548
549	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #549
550	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #550
551	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #551
552	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #552
553	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #553
554	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #554
555	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #555
556	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #556
557	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #557
558	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #558
559	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #559
560	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #560
561	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #561
562	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #562
563	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #563
564	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #564
565	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #565
566	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #566
567	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #567
568	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #568
569	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #569
570	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #570
571	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #571
572	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #572
573	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #573
574	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #574
575	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #575
576	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #576
577	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #577
578	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #578
579	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #579
580	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #580
581	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #581
582	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #582
583	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #583
584	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #584
585	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #585
586	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #586
587	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #587
588	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #588
589	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #589
590	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #590
591	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #591
592	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #592
593	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #593
594	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #594
595	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #595
596	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #596
597	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #597
598	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #598
599	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #599
600	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #600
601	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #601
602	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #602
603	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #603
604	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #604
605	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #605
606	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #606
607	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #607
608	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #608
609	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #609
610	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #610
611	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #611
612	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #612
613	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #613
614	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #614
615	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #615
616	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #616
617	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #617
618	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #618
619	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #619
620	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #620
621	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #621
622	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #622
623	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #623
624	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #624
625	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #625
626	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #626
627	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #627
628	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #628
629	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #629
630	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #630
631	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #631
632	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #632
633	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #633
634	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #634
635	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #635
636	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #636
637	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #637
638	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #638
639	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #639
640	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #640
641	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #641
642	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #642
643	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #643
644	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #644
645	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #645
646	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #646
647	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #647
648	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #648
649	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #649
650	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #650
651	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #651
652	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #652
653	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #653
654	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #654
655	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #655
656	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #656
657	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #657
658	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #658
659	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #659
660	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #660
661	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #661
662	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #662
663	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #663
664	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #664
665	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #665
666	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #666
667	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #667
668	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #668
669	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #669
670	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #670
671	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #671
672	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #672
673	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #673
674	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #674
675	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #675
676	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #676
677	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #677
678	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #678
679	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #679
680	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #680
681	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #681
682	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #682
683	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #683
684	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #684
685	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #685
686	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #686
687	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #687
688	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #688
689	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #689
690	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #690
691	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #691
692	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #692
693	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #693
694	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #694
695	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #695
696	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #696
697	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #697
698	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #698
699	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #699
700	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #700
701	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #701
702	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #702
703	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #703
704	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #704
705	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #705
706	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #706
707	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #707
708	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #708
709	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #709
710	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #710
711	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #711
712	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #712
713	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #713
714	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #714
715	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #715
716	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #716
717	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #717
718	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #718
719	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #719
720	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #720
721	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #721
722	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #722
723	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #723
724	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #724
725	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #725
726	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #726
727	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #727
728	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #728
729	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #729
730	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #730
731	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #731
732	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #732
733	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #733
734	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #734
735	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #735
736	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #736
737	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #737
738	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #738
739	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #739
740	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #740
741	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #741
742	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #742
743	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #743
744	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #744
745	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #745
746	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #746
747	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #747
748	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #748
749	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #749
750	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #750
751	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #751
752	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #752
753	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #753
754	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #754
755	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #755
756	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #756
757	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #757
758	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #758
759	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #759
760	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #760
761	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #761
762	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #762
763	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #763
764	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #764
765	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #765
766	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #766
767	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #767
768	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #768
769	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #769
770	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #770
771	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #771
772	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #772
773	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #773
774	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #774
775	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #775
776	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #776
777	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #777
778	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #778
779	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #779
780	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #780
781	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #781
782	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #782
783	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #783
784	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #784
785	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #785
786	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #786
787	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #787
788	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #788
789	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #789
790	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #790
791	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #791
792	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #792
793	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #793
794	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #794
795	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #795
796	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #796
797	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #797
798	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #798
799	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #799
800	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #800
801	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #801
802	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #802
803	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #803
804	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #804
805	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #805
806	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #806
807	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #807
808	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #808
809	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #809
810	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #810
811	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #811
812	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #812
813	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #813
814	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #814
815	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #815
816	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #816
817	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #817
818	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #818
819	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #819
820	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #820
821	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #821
822	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #822
823	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #823
824	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #824
825	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #825
826	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #826
827	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #827
828	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #828
829	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #829
830	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #830
831	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #831
832	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #832
833	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #833
834	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #834
835	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #835
836	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #836
837	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #837
838	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #838
839	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #839
840	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #840
841	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #841
842	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #842
843	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #843
844	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #844
845	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #845
846	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #846
847	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #847
848	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #848
849	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #849
850	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #850
851	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #851
852	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #852
853	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #853
854	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #854
855	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #855
856	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #856
857	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #857
858	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #858
859	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #859
860	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #860
861	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #861
862	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #862
863	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #863
864	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #864
865	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #865
866	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #866
867	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #867
868	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #868
869	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #869
870	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #870
871	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #871
872	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #872
873	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #873
874	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #874
875	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #875
876	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #876
877	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #877
878	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #878
879	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #879
880	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #880
881	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #881
882	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #882
883	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #883
884	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #884
885	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #885
886	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #886
887	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #887
888	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #888
889	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #889
890	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #890
891	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #891
892	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #892
893	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #893
894	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #894
895	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #895
896	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #896
897	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #897
898	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #898
899	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #899
900	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #900
901	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #901
902	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #902
903	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #903
904	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #904
905	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #905
906	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #906
907	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #907
908	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #908
909	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #909
910	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #910
911	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #911
912	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #912
913	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #913
914	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #914
915	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #915
916	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #916
917	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #917
918	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #918
919	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #919
920	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #920
921	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #921
922	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #922
923	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #923
924	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #924
925	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #925
926	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #926
927	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #927
928	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #928
929	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #929
930	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #930
931	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #931
932	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #932
933	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #933
934	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #934
935	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #935
936	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #936
937	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #937
938	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #938
939	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #939
940	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #940
941	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #941
942	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #942
943	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #943
944	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #944
945	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #945
946	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #946
947	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #947
948	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #948
949	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #949
950	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #950
951	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #951
952	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #952
953	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #953
954	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #954
955	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #955
956	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #956
957	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #957
958	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #958
959	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #959
960	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #960
961	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #961
962	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #962
963	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #963
964	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #964
965	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #965
966	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #966
967	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #967
968	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #968
969	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #969
970	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #970
971	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #971
972	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #972
973	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #973
974	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #974
975	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #975
976	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #976
977	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #977
978	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #978
979	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #979
980	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #980
981	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #981
982	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #982
983	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #983
984	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #984
985	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #985
986	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #986
987	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #987
988	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #988
989	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #989
990	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #990
991	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #991
992	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #992
993	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #993
994	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #994
995	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #995
996	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #996
997	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #997
998	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #998
999	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #999
1000	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #1000
1001	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #1001
1002	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #1002
1003	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #1003
1004	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #1004
1005	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #1005
1006	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #1006
1007	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #1007
1008	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #1008
1009	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #1009
1010	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #1010
1011	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #1011
1012	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #1012
1013	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #1013
1014	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #1014
1015	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #1015
1016	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #1016
1017	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #1017
1018	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #1018
1019	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #1019
1020	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #1020
1021	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #1021
1022	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #1022
1023	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #1023
1024	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #1024
1025	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #1025
1026	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #1026
1027	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #1027
1028	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #1028
1029	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #1029
1030	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #1030
1031	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #1031
1032	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #1032
1033	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #1033
1034	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #1034
1035	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #1035
1036	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #1036
1037	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #1037
1038	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #1038
1039	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #1039
1040	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #1040
1041	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #1041
1042	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #1042
1043	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #1043
1044	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #1044
1045	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #1045
1046	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #1046
1047	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #1047
1048	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #1048
1049	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #1049
1050	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #1050
1051	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #1051
1052	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #1052
1053	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #1053
1054	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #1054
1055	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #1055
1056	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #1056
1057	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #1057
1058	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #1058
1059	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #1059
1060	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #1060
1061	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #1061
1062	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #1062
1063	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #1063
1064	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #1064
1065	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #1065
1066	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #1066
1067	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #1067
1068	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #1068
1069	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #1069
1070	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #1070
1071	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #1071
1072	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #1072
1073	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #1073
1074	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #1074
1075	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #1075
1076	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #1076
1077	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #1077
1078	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #1078
1079	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #1079
1080	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #1080
1081	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #1081
1082	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #1082
1083	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #1083
1084	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #1084
1085	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #1085
1086	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #1086
1087	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #1087
1088	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #1088
1089	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #1089
1090	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #1090
1091	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #1091
1092	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #1092
1093	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #1093
1094	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #1094
1095	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #1095
1096	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #1096
1097	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #1097
1098	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #1098
1099	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #1099
1100	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #1100
1101	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #1101
1102	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #1102
1103	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #1103
1104	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #1104
1105	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #1105
1106	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #1106
1107	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #1107
1108	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #1108
1109	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #1109
1110	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #1110
1111	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #1111
1112	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #1112
1113	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #1113
1114	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #1114
1115	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #1115
1116	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #1116
1117	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #1117
1118	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #1118
1119	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #1119
1120	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #1120
1121	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #1121
1122	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #1122
1123	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #1123
1124	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #1124
1125	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #1125
1126	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #1126
1127	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #1127
1128	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #1128
1129	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #1129
1130	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #1130
1131	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #1131
1132	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #1132
1133	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #1133
1134	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #1134
1135	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #1135
1136	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #1136
1137	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #1137
1138	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #1138
1139	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #1139
1140	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #1140
1141	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #1141
1142	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #1142
1143	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #1143
1144	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #1144
1145	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #1145
1146	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #1146
1147	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #1147
1148	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #1148
1149	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #1149
1150	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #1150
1151	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #1151
1152	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #1152
1153	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #1153
1154	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #1154
1155	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #1155
1156	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #1156
1157	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #1157
1158	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #1158
1159	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #1159
1160	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #1160
1161	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #1161
1162	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #1162
1163	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #1163
1164	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #1164
1165	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #1165
1166	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #1166
1167	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #1167
1168	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #1168
1169	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #1169
1170	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #1170
1171	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #1171
1172	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #1172
1173	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #1173
1174	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #1174
1175	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #1175
1176	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #1176
1177	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #1177
1178	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #1178
1179	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #1179
1180	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #1180
1181	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #1181
1182	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #1182
1183	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #1183
1184	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #1184
1185	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #1185
1186	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #1186
1187	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #1187
1188	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #1188
1189	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #1189
1190	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #1190
1191	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #1191
1192	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #1192
1193	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #1193
1194	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #1194
1195	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #1195
1196	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #1196
1197	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #1197
1198	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #1198
1199	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #1199
1200	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #1200
1201	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #1201
1202	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #1202
1203	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #1203
1204	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #1204
1205	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #1205
1206	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #1206
1207	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #1207
1208	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #1208
1209	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #1209
1210	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #1210
1211	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #1211
1212	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #1212
1213	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #1213
1214	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #1214
1215	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #1215
1216	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #1216
1217	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #1217
1218	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #1218
1219	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #1219
1220	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #1220
1221	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #1221
1222	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #1222
1223	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #1223
1224	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #1224
1225	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #1225
1226	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #1226
1227	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #1227
1228	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #1228
1229	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #1229
1230	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #1230
1231	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #1231
1232	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #1232
1233	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #1233
1234	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #1234
1235	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #1235
1236	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #1236
1237	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #1237
1238	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #1238
1239	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #1239
1240	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #1240
1241	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #1241
1242	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #1242
1243	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #1243
1244	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #1244
1245	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #1245
1246	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #1246
1247	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #1247
1248	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #1248
1249	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #1249
1250	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #1250
1251	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #1251
1252	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #1252
1253	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #1253
1254	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #1254
1255	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #1255
1256	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #1256
1257	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #1257
1258	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #1258
1259	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #1259
1260	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #1260
1261	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #1261
1262	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #1262
1263	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #1263
1264	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #1264
1265	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #1265
1266	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #1266
1267	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #1267
1268	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #1268
1269	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #1269
1270	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #1270
1271	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #1271
1272	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #1272
1273	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #1273
1274	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #1274
1275	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #1275
1276	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #1276
1277	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #1277
1278	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #1278
1279	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #1279
1280	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #1280
1281	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #1281
1282	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #1282
1283	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #1283
1284	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #1284
1285	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #1285
1286	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #1286
1287	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #1287
1288	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #1288
1289	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #1289
1290	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #1290
1291	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #1291
1292	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #1292
1293	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #1293
1294	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #1294
1295	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #1295
1296	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #1296
1297	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #1297
1298	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #1298
1299	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #1299
1300	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #1300
1301	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #1301
1302	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #1302
1303	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #1303
1304	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #1304
1305	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #1305
1306	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #1306
1307	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #1307
1308	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #1308
1309	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #1309
1310	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #1310
1311	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #1311
1312	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #1312
1313	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #1313
1314	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #1314
1315	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #1315
1316	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #1316
1317	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #1317
1318	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #1318
1319	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #1319
1320	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #1320
1321	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #1321
1322	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #1322
1323	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #1323
1324	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #1324
1325	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #1325
1326	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #1326
1327	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #1327
1328	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #1328
1329	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #1329
1330	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #1330
1331	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #1331
1332	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #1332
1333	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #1333
1334	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #1334
1335	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #1335
1336	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #1336
1337	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #1337
1338	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #1338
1339	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #1339
1340	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #1340
1341	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #1341
1342	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #1342
1343	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #1343
1344	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #1344
1345	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #1345
1346	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #1346
1347	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #1347
1348	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #1348
1349	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #1349
1350	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #1350
1351	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #1351
1352	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #1352
1353	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #1353
1354	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #1354
1355	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #1355
1356	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #1356
1357	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #1357
1358	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #1358
1359	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #1359
1360	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #1360
1361	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #1361
1362	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #1362
1363	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #1363
1364	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #1364
1365	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #1365
1366	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #1366
1367	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #1367
1368	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #1368
1369	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #1369
1370	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #1370
1371	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #1371
1372	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #1372
1373	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #1373
1374	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #1374
1375	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #1375
1376	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #1376
1377	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #1377
1378	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #1378
1379	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #1379
1380	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #1380
1381	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #1381
1382	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #1382
1383	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #1383
1384	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #1384
1385	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #1385
1386	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #1386
1387	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #1387
1388	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #1388
1389	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #1389
1390	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #1390
1391	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #1391
1392	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #1392
1393	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #1393
1394	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #1394
1395	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #1395
1396	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #1396
1397	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #1397
1398	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #1398
1399	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #1399
1400	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #1400
1401	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #1401
1402	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #1402
1403	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #1403
1404	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #1404
1405	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #1405
1406	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #1406
1407	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #1407
1408	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #1408
1409	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #1409
1410	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #1410
1411	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #1411
1412	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #1412
1413	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #1413
1414	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #1414
1415	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #1415
1416	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #1416
1417	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #1417
1418	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #1418
1419	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #1419
1420	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #1420
1421	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #1421
1422	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #1422
1423	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #1423
1424	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #1424
1425	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #1425
1426	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #1426
1427	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #1427
1428	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #1428
1429	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #1429
1430	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #1430
1431	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #1431
1432	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #1432
1433	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #1433
1434	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #1434
1435	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #1435
1436	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #1436
1437	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #1437
1438	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #1438
1439	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #1439
1440	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #1440
1441	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #1441
1442	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #1442
1443	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #1443
1444	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #1444
1445	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #1445
1446	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #1446
1447	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #1447
1448	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #1448
1449	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #1449
1450	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #1450
1451	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #1451
1452	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #1452
1453	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #1453
1454	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #1454
1455	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #1455
1456	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #1456
1457	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #1457
1458	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #1458
1459	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #1459
1460	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #1460
1461	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #1461
1462	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #1462
1463	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #1463
1464	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #1464
1465	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #1465
1466	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #1466
1467	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #1467
1468	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #1468
1469	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #1469
1470	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #1470
1471	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #1471
1472	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #1472
1473	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #1473
1474	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #1474
1475	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #1475
1476	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #1476
1477	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #1477
1478	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #1478
1479	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #1479
1480	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #1480
1481	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #1481
1482	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #1482
1483	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #1483
1484	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #1484
1485	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #1485
1486	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #1486
1487	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #1487
1488	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #1488
1489	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #1489
1490	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #1490
1491	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #1491
1492	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #1492
1493	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #1493
1494	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #1494
1495	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #1495
1496	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #1496
1497	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #1497
1498	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #1498
1499	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #1499
1500	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #1500
1501	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #1501
1502	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #1502
1503	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #1503
1504	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #1504
1505	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #1505
1506	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #1506
1507	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #1507
1508	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #1508
1509	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #1509
1510	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #1510
1511	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #1511
1512	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #1512
1513	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #1513
1514	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #1514
1515	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #1515
1516	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #1516
1517	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #1517
1518	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #1518
1519	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #1519
1520	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #1520
1521	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #1521
1522	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #1522
1523	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #1523
1524	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #1524
1525	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #1525
1526	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #1526
1527	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #1527
1528	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #1528
1529	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #1529
1530	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #1530
1531	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #1531
1532	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #1532
1533	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #1533
1534	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #1534
1535	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #1535
1536	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #1536
1537	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #1537
1538	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #1538
1539	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #1539
1540	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #1540
1541	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #1541
1542	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #1542
1543	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #1543
1544	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #1544
1545	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #1545
1546	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #1546
1547	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #1547
1548	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #1548
1549	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #1549
1550	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #1550
1551	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #1551
1552	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #1552
1553	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #1553
1554	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #1554
1555	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #1555
1556	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #1556
1557	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #1557
1558	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #1558
1559	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #1559
1560	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #1560
1561	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #1561
1562	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #1562
1563	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #1563
1564	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #1564
1565	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #1565
1566	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #1566
1567	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #1567
1568	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #1568
1569	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #1569
1570	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #1570
1571	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #1571
1572	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #1572
1573	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #1573
1574	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #1574
1575	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #1575
1576	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #1576
1577	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #1577
1578	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #1578
1579	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #1579
1580	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #1580
1581	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #1581
1582	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #1582
1583	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #1583
1584	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #1584
1585	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #1585
1586	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #1586
1587	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #1587
1588	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #1588
1589	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #1589
1590	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #1590
1591	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #1591
1592	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #1592
1593	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #1593
1594	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #1594
1595	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #1595
1596	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #1596
1597	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #1597
1598	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #1598
1599	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #1599
1600	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #1600
1601	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #1601
1602	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #1602
1603	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #1603
1604	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #1604
1605	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #1605
1606	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #1606
1607	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #1607
1608	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #1608
1609	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #1609
1610	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #1610
1611	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #1611
1612	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #1612
1613	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #1613
1614	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #1614
1615	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #1615
1616	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #1616
1617	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #1617
1618	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #1618
1619	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #1619
1620	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #1620
1621	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #1621
1622	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #1622
1623	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #1623
1624	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #1624
1625	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #1625
1626	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #1626
1627	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #1627
1628	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #1628
1629	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #1629
1630	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #1630
1631	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #1631
1632	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #1632
1633	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #1633
1634	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #1634
1635	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #1635
1636	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #1636
1637	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #1637
1638	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #1638
1639	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #1639
1640	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #1640
1641	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #1641
1642	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #1642
1643	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #1643
1644	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #1644
1645	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #1645
1646	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #1646
1647	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #1647
1648	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #1648
1649	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #1649
1650	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #1650
1651	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #1651
1652	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #1652
1653	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #1653
1654	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #1654
1655	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #1655
1656	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #1656
1657	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #1657
1658	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #1658
1659	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #1659
1660	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #1660
1661	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #1661
1662	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #1662
1663	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #1663
1664	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #1664
1665	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #1665
1666	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #1666
1667	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #1667
1668	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #1668
1669	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #1669
1670	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #1670
1671	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #1671
1672	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #1672
1673	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #1673
1674	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #1674
1675	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #1675
1676	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #1676
1677	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #1677
1678	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #1678
1679	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #1679
1680	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #1680
1681	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #1681
1682	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #1682
1683	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #1683
1684	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #1684
1685	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #1685
1686	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #1686
1687	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #1687
1688	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #1688
1689	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #1689
1690	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #1690
1691	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #1691
1692	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #1692
1693	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #1693
1694	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #1694
1695	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #1695
1696	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #1696
1697	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #1697
1698	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #1698
1699	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #1699
1700	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #1700
1701	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #1701
1702	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #1702
1703	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #1703
1704	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #1704
1705	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #1705
1706	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #1706
1707	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #1707
1708	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #1708
1709	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #1709
1710	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #1710
1711	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #1711
1712	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #1712
1713	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #1713
1714	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #1714
1715	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #1715
1716	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #1716
1717	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #1717
1718	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #1718
1719	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #1719
1720	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #1720
1721	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #1721
1722	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #1722
1723	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #1723
1724	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #1724
1725	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #1725
1726	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #1726
1727	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #1727
1728	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #1728
1729	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #1729
1730	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #1730
1731	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #1731
1732	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #1732
1733	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #1733
1734	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #1734
1735	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #1735
1736	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #1736
1737	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #1737
1738	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #1738
1739	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #1739
1740	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #1740
1741	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #1741
1742	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #1742
1743	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #1743
1744	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #1744
1745	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #1745
1746	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #1746
1747	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #1747
1748	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #1748
1749	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #1749
1750	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #1750
1751	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #1751
1752	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #1752
1753	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #1753
1754	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #1754
1755	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #1755
1756	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #1756
1757	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #1757
1758	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #1758
1759	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #1759
1760	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #1760
1761	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #1761
1762	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #1762
1763	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #1763
1764	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #1764
1765	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #1765
1766	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #1766
1767	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #1767
1768	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #1768
1769	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #1769
1770	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #1770
1771	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #1771
1772	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #1772
1773	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #1773
1774	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #1774
1775	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #1775
1776	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #1776
1777	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #1777
1778	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #1778
1779	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #1779
1780	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #1780
1781	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #1781
1782	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #1782
1783	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #1783
1784	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #1784
1785	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #1785
1786	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #1786
1787	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #1787
1788	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #1788
1789	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #1789
1790	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #1790
1791	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #1791
1792	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #1792
1793	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #1793
1794	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #1794
1795	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #1795
1796	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #1796
1797	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #1797
1798	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #1798
1799	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #1799
1800	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #1800
1801	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #1801
1802	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #1802
1803	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #1803
1804	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #1804
1805	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #1805
1806	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #1806
1807	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #1807
1808	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #1808
1809	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #1809
1810	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #1810
1811	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #1811
1812	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #1812
1813	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #1813
1814	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #1814
1815	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #1815
1816	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #1816
1817	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #1817
1818	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #1818
1819	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #1819
1820	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #1820
1821	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #1821
1822	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #1822
1823	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #1823
1824	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #1824
1825	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #1825
1826	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #1826
1827	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #1827
1828	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #1828
1829	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #1829
1830	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #1830
1831	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #1831
1832	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #1832
1833	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #1833
1834	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #1834
1835	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #1835
1836	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #1836
1837	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #1837
1838	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #1838
1839	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #1839
1840	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #1840
1841	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #1841
1842	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #1842
1843	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #1843
1844	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #1844
1845	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #1845
1846	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #1846
1847	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #1847
1848	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #1848
1849	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #1849
1850	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #1850
1851	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #1851
1852	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #1852
1853	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #1853
1854	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #1854
1855	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #1855
1856	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #1856
1857	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #1857
1858	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #1858
1859	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #1859
1860	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #1860
1861	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #1861
1862	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #1862
1863	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #1863
1864	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #1864
1865	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #1865
1866	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #1866
1867	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #1867
1868	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #1868
1869	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #1869
1870	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #1870
1871	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #1871
1872	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #1872
1873	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #1873
1874	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #1874
1875	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #1875
1876	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #1876
1877	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #1877
1878	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #1878
1879	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #1879
1880	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #1880
1881	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #1881
1882	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #1882
1883	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #1883
1884	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #1884
1885	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #1885
1886	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #1886
1887	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #1887
1888	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #1888
1889	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #1889
1890	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #1890
1891	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #1891
1892	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #1892
1893	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #1893
1894	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #1894
1895	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #1895
1896	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #1896
1897	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #1897
1898	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #1898
1899	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #1899
1900	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #1900
1901	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #1901
1902	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #1902
1903	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #1903
1904	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #1904
1905	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #1905
1906	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #1906
1907	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #1907
1908	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #1908
1909	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #1909
1910	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #1910
1911	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #1911
1912	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #1912
1913	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #1913
1914	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #1914
1915	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #1915
1916	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #1916
1917	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #1917
1918	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #1918
1919	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #1919
1920	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #1920
1921	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #1921
1922	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #1922
1923	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #1923
1924	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #1924
1925	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #1925
1926	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #1926
1927	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #1927
1928	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #1928
1929	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #1929
1930	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #1930
1931	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #1931
1932	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #1932
1933	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #1933
1934	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #1934
1935	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #1935
1936	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #1936
1937	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #1937
1938	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #1938
1939	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #1939
1940	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #1940
1941	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #1941
1942	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #1942
1943	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #1943
1944	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #1944
1945	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #1945
1946	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #1946
1947	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #1947
1948	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #1948
1949	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #1949
1950	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #1950
1951	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #1951
1952	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #1952
1953	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #1953
1954	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #1954
1955	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #1955
1956	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #1956
1957	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #1957
1958	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #1958
1959	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #1959
1960	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #1960
1961	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #1961
1962	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #1962
1963	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #1963
1964	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #1964
1965	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #1965
1966	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #1966
1967	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #1967
1968	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #1968
1969	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #1969
1970	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #1970
1971	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #1971
1972	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #1972
1973	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #1973
1974	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #1974
1975	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #1975
1976	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #1976
1977	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #1977
1978	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #1978
1979	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #1979
1980	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #1980
1981	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #1981
1982	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #1982
1983	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #1983
1984	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #1984
1985	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #1985
1986	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #1986
1987	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #1987
1988	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #1988
1989	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #1989
1990	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #1990
1991	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #1991
1992	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #1992
1993	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #1993
1994	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #1994
1995	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #1995
1996	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #1996
1997	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #1997
1998	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #1998
1999	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #1999
2000	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #2000
2001	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #2001
2002	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #2002
2003	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #2003
2004	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #2004
2005	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #2005
2006	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #2006
2007	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #2007
2008	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #2008
2009	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #2009
2010	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #2010
2011	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #2011
2012	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #2012
2013	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #2013
2014	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #2014
2015	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #2015
2016	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #2016
2017	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #2017
2018	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #2018
2019	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #2019
2020	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #2020
2021	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #2021
2022	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #2022
2023	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #2023
2024	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #2024
2025	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #2025
2026	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #2026
2027	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #2027
2028	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #2028
2029	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #2029
2030	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #2030
2031	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #2031
2032	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #2032
2033	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #2033
2034	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #2034
2035	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #2035
2036	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #2036
2037	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #2037
2038	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #2038
2039	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #2039
2040	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #2040
2041	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #2041
2042	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #2042
2043	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #2043
2044	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #2044
2045	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #2045
2046	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #2046
2047	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #2047
2048	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #2048
2049	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #2049
2050	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #2050
2051	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #2051
2052	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #2052
2053	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #2053
2054	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #2054
2055	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #2055
2056	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #2056
2057	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #2057
2058	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #2058
2059	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #2059
2060	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #2060
2061	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #2061
2062	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #2062
2063	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #2063
2064	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #2064
2065	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #2065
2066	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #2066
2067	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #2067
2068	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #2068
2069	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #2069
2070	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #2070
2071	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #2071
2072	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #2072
2073	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #2073
2074	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #2074
2075	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #2075
2076	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #2076
2077	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #2077
2078	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #2078
2079	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #2079
2080	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #2080
2081	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #2081
2082	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #2082
2083	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #2083
2084	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #2084
2085	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #2085
2086	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #2086
2087	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #2087
2088	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #2088
2089	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #2089
2090	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #2090
2091	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #2091
2092	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #2092
2093	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #2093
2094	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #2094
2095	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #2095
2096	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #2096
2097	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #2097
2098	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #2098
2099	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #2099
2100	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #2100
2101	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #2101
2102	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #2102
2103	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #2103
2104	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #2104
2105	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #2105
2106	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #2106
2107	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #2107
2108	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #2108
2109	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #2109
2110	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #2110
2111	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #2111
2112	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #2112
2113	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #2113
2114	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #2114
2115	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #2115
2116	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #2116
2117	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #2117
2118	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #2118
2119	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #2119
2120	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #2120
2121	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #2121
2122	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #2122
2123	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #2123
2124	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #2124
2125	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #2125
2126	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #2126
2127	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #2127
2128	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #2128
2129	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #2129
2130	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #2130
2131	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #2131
2132	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #2132
2133	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #2133
2134	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #2134
2135	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #2135
2136	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #2136
2137	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #2137
2138	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #2138
2139	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #2139
2140	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #2140
2141	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #2141
2142	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #2142
2143	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #2143
2144	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #2144
2145	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #2145
2146	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #2146
2147	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #2147
2148	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #2148
2149	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #2149
2150	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #2150
2151	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #2151
2152	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #2152
2153	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #2153
2154	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #2154
2155	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #2155
2156	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #2156
2157	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #2157
2158	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #2158
2159	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #2159
2160	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #2160
2161	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #2161
2162	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #2162
2163	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #2163
2164	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #2164
2165	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #2165
2166	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #2166
2167	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #2167
2168	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #2168
2169	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #2169
2170	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #2170
2171	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #2171
2172	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #2172
2173	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #2173
2174	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #2174
2175	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #2175
2176	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #2176
2177	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #2177
2178	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #2178
2179	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #2179
2180	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #2180
2181	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #2181
2182	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #2182
2183	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #2183
2184	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #2184
2185	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #2185
2186	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #2186
2187	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #2187
2188	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #2188
2189	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #2189
2190	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #2190
2191	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #2191
2192	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #2192
2193	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #2193
2194	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #2194
2195	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #2195
2196	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #2196
2197	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #2197
2198	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #2198
2199	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #2199
2200	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #2200
2201	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #2201
2202	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #2202
2203	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #2203
2204	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #2204
2205	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #2205
2206	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #2206
2207	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #2207
2208	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #2208
2209	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #2209
2210	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #2210
2211	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #2211
2212	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #2212
2213	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #2213
2214	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #2214
2215	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #2215
2216	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #2216
2217	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #2217
2218	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #2218
2219	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #2219
2220	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #2220
2221	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #2221
2222	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #2222
2223	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #2223
2224	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #2224
2225	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #2225
2226	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #2226
2227	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #2227
2228	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #2228
2229	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #2229
2230	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #2230
2231	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #2231
2232	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #2232
2233	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #2233
2234	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #2234
2235	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #2235
2236	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #2236
2237	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #2237
2238	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #2238
2239	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #2239
2240	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #2240
2241	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #2241
2242	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #2242
2243	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #2243
2244	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #2244
2245	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #2245
2246	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #2246
2247	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #2247
2248	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #2248
2249	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #2249
2250	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #2250
2251	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #2251
2252	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #2252
2253	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #2253
2254	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #2254
2255	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #2255
2256	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #2256
2257	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #2257
2258	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #2258
2259	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #2259
2260	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #2260
2261	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #2261
2262	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #2262
2263	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #2263
2264	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #2264
2265	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #2265
2266	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #2266
2267	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #2267
2268	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #2268
2269	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #2269
2270	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #2270
2271	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #2271
2272	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #2272
2273	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #2273
2274	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #2274
2275	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #2275
2276	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #2276
2277	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #2277
2278	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #2278
2279	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #2279
2280	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #2280
2281	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #2281
2282	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #2282
2283	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #2283
2284	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #2284
2285	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #2285
2286	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #2286
2287	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #2287
2288	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #2288
2289	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #2289
2290	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #2290
2291	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #2291
2292	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #2292
2293	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #2293
2294	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #2294
2295	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #2295
2296	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #2296
2297	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #2297
2298	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #2298
2299	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #2299
2300	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #2300
2301	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #2301
2302	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #2302
2303	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #2303
2304	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #2304
2305	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #2305
2306	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #2306
2307	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #2307
2308	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #2308
2309	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #2309
2310	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #2310
2311	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #2311
2312	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #2312
2313	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #2313
2314	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #2314
2315	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #2315
2316	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #2316
2317	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #2317
2318	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #2318
2319	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #2319
2320	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #2320
2321	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #2321
2322	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #2322
2323	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #2323
2324	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #2324
2325	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #2325
2326	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #2326
2327	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #2327
2328	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #2328
2329	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #2329
2330	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #2330
2331	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #2331
2332	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #2332
2333	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #2333
2334	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #2334
2335	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #2335
2336	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #2336
2337	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #2337
2338	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #2338
2339	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #2339
2340	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #2340
2341	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #2341
2342	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #2342
2343	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #2343
2344	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #2344
2345	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #2345
2346	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #2346
2347	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #2347
2348	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #2348
2349	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #2349
2350	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #2350
2351	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #2351
2352	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #2352
2353	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #2353
2354	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #2354
2355	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #2355
2356	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #2356
2357	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #2357
2358	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #2358
2359	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #2359
2360	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #2360
2361	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #2361
2362	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #2362
2363	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #2363
2364	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #2364
2365	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #2365
2366	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #2366
2367	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #2367
2368	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #2368
2369	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #2369
2370	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #2370
2371	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #2371
2372	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #2372
2373	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #2373
2374	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #2374
2375	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #2375
2376	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #2376
2377	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #2377
2378	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #2378
2379	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #2379
2380	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #2380
2381	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #2381
2382	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #2382
2383	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #2383
2384	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #2384
2385	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #2385
2386	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #2386
2387	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #2387
2388	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #2388
2389	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #2389
2390	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #2390
2391	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #2391
2392	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #2392
2393	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #2393
2394	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #2394
2395	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #2395
2396	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #2396
2397	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #2397
2398	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #2398
2399	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #2399
2400	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #2400
2401	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #2401
2402	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #2402
2403	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #2403
2404	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #2404
2405	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #2405
2406	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #2406
2407	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #2407
2408	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #2408
2409	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #2409
2410	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #2410
2411	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #2411
2412	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #2412
2413	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #2413
2414	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #2414
2415	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #2415
2416	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #2416
2417	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #2417
2418	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #2418
2419	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #2419
2420	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #2420
2421	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #2421
2422	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #2422
2423	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #2423
2424	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #2424
2425	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #2425
2426	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #2426
2427	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #2427
2428	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #2428
2429	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #2429
2430	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #2430
2431	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #2431
2432	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #2432
2433	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #2433
2434	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #2434
2435	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #2435
2436	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #2436
2437	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #2437
2438	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #2438
2439	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #2439
2440	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #2440
2441	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #2441
2442	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #2442
2443	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #2443
2444	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #2444
2445	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #2445
2446	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #2446
2447	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #2447
2448	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #2448
2449	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #2449
2450	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #2450
2451	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #2451
2452	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #2452
2453	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #2453
2454	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #2454
2455	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #2455
2456	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #2456
2457	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #2457
2458	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #2458
2459	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #2459
2460	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #2460
2461	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #2461
2462	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #2462
2463	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #2463
2464	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #2464
2465	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #2465
2466	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #2466
2467	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #2467
2468	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #2468
2469	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #2469
2470	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #2470
2471	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #2471
2472	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #2472
2473	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #2473
2474	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #2474
2475	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #2475
2476	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #2476
2477	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #2477
2478	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #2478
2479	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #2479
2480	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #2480
2481	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #2481
2482	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #2482
2483	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #2483
2484	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #2484
2485	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #2485
2486	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #2486
2487	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #2487
2488	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #2488
2489	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #2489
2490	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #2490
2491	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #2491
2492	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #2492
2493	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #2493
2494	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #2494
2495	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #2495
2496	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #2496
2497	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #2497
2498	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #2498
2499	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #2499
2500	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #2500
2501	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #2501
2502	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #2502
2503	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #2503
2504	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #2504
2505	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #2505
2506	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #2506
2507	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #2507
2508	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #2508
2509	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #2509
2510	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #2510
2511	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #2511
2512	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #2512
2513	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #2513
2514	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #2514
2515	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #2515
2516	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #2516
2517	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #2517
2518	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #2518
2519	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #2519
2520	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #2520
2521	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #2521
2522	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #2522
2523	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #2523
2524	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #2524
2525	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #2525
2526	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #2526
2527	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #2527
2528	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #2528
2529	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #2529
2530	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #2530
2531	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #2531
2532	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #2532
2533	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #2533
2534	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #2534
2535	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #2535
2536	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #2536
2537	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #2537
2538	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #2538
2539	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #2539
2540	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #2540
2541	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #2541
2542	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #2542
2543	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #2543
2544	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #2544
2545	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #2545
2546	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #2546
2547	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #2547
2548	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #2548
2549	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #2549
2550	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #2550
2551	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #2551
2552	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #2552
2553	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #2553
2554	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #2554
2555	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #2555
2556	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #2556
2557	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #2557
2558	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #2558
2559	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #2559
2560	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #2560
2561	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #2561
2562	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #2562
2563	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #2563
2564	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #2564
2565	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #2565
2566	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #2566
2567	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #2567
2568	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #2568
2569	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #2569
2570	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #2570
2571	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #2571
2572	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #2572
2573	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #2573
2574	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #2574
2575	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #2575
2576	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #2576
2577	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #2577
2578	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #2578
2579	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #2579
2580	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #2580
2581	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #2581
2582	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #2582
2583	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #2583
2584	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #2584
2585	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #2585
2586	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #2586
2587	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #2587
2588	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #2588
2589	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #2589
2590	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #2590
2591	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #2591
2592	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #2592
2593	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #2593
2594	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #2594
2595	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #2595
2596	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #2596
2597	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #2597
2598	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #2598
2599	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #2599
2600	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #2600
2601	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #2601
2602	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #2602
2603	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #2603
2604	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #2604
2605	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #2605
2606	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #2606
2607	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #2607
2608	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #2608
2609	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #2609
2610	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #2610
2611	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #2611
2612	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #2612
2613	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #2613
2614	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #2614
2615	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #2615
2616	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #2616
2617	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #2617
2618	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #2618
2619	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #2619
2620	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #2620
2621	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #2621
2622	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #2622
2623	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #2623
2624	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #2624
2625	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #2625
2626	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #2626
2627	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #2627
2628	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #2628
2629	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #2629
2630	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #2630
2631	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #2631
2632	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #2632
2633	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #2633
2634	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #2634
2635	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #2635
2636	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #2636
2637	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #2637
2638	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #2638
2639	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #2639
2640	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #2640
2641	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #2641
2642	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #2642
2643	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #2643
2644	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #2644
2645	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #2645
2646	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #2646
2647	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #2647
2648	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #2648
2649	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #2649
2650	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #2650
2651	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #2651
2652	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #2652
2653	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #2653
2654	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #2654
2655	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #2655
2656	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #2656
2657	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #2657
2658	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #2658
2659	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #2659
2660	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #2660
2661	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #2661
2662	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #2662
2663	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #2663
2664	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #2664
2665	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #2665
2666	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #2666
2667	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #2667
2668	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #2668
2669	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #2669
2670	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #2670
2671	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #2671
2672	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #2672
2673	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #2673
2674	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #2674
2675	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #2675
2676	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #2676
2677	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #2677
2678	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #2678
2679	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #2679
2680	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #2680
2681	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #2681
2682	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #2682
2683	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #2683
2684	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #2684
2685	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #2685
2686	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #2686
2687	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #2687
2688	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #2688
2689	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #2689
2690	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #2690
2691	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #2691
2692	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #2692
2693	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #2693
2694	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #2694
2695	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #2695
2696	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #2696
2697	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #2697
2698	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #2698
2699	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #2699
2700	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #2700
2701	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #2701
2702	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #2702
2703	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #2703
2704	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #2704
2705	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #2705
2706	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #2706
2707	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #2707
2708	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #2708
2709	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #2709
2710	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #2710
2711	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #2711
2712	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #2712
2713	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #2713
2714	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #2714
2715	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #2715
2716	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #2716
2717	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #2717
2718	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #2718
2719	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #2719
2720	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #2720
2721	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #2721
2722	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #2722
2723	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #2723
2724	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #2724
2725	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #2725
2726	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #2726
2727	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #2727
2728	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #2728
2729	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #2729
2730	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #2730
2731	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #2731
2732	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #2732
2733	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #2733
2734	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #2734
2735	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #2735
2736	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #2736
2737	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #2737
2738	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #2738
2739	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #2739
2740	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #2740
2741	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #2741
2742	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #2742
2743	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #2743
2744	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #2744
2745	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #2745
2746	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #2746
2747	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #2747
2748	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #2748
2749	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #2749
2750	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #2750
2751	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #2751
2752	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #2752
2753	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #2753
2754	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #2754
2755	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #2755
2756	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #2756
2757	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #2757
2758	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #2758
2759	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #2759
2760	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #2760
2761	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #2761
2762	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #2762
2763	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #2763
2764	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #2764
2765	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #2765
2766	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #2766
2767	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #2767
2768	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #2768
2769	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #2769
2770	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #2770
2771	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #2771
2772	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #2772
2773	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #2773
2774	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #2774
2775	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #2775
2776	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #2776
2777	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #2777
2778	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #2778
2779	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #2779
2780	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #2780
2781	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #2781
2782	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #2782
2783	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #2783
2784	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #2784
2785	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #2785
2786	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #2786
2787	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #2787
2788	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #2788
2789	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #2789
2790	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #2790
2791	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #2791
2792	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #2792
2793	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #2793
2794	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #2794
2795	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #2795
2796	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #2796
2797	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #2797
2798	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #2798
2799	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #2799
2800	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #2800
2801	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #2801
2802	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #2802
2803	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #2803
2804	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #2804
2805	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #2805
2806	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #2806
2807	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #2807
2808	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #2808
2809	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #2809
2810	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #2810
2811	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #2811
2812	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #2812
2813	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #2813
2814	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #2814
2815	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #2815
2816	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #2816
2817	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #2817
2818	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #2818
2819	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #2819
2820	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #2820
2821	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #2821
2822	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #2822
2823	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #2823
2824	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #2824
2825	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #2825
2826	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #2826
2827	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #2827
2828	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #2828
2829	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #2829
2830	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #2830
2831	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #2831
2832	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #2832
2833	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #2833
2834	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #2834
2835	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #2835
2836	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #2836
2837	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #2837
2838	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #2838
2839	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #2839
2840	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #2840
2841	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #2841
2842	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #2842
2843	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #2843
2844	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #2844
2845	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #2845
2846	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #2846
2847	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #2847
2848	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #2848
2849	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #2849
2850	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #2850
2851	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #2851
2852	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #2852
2853	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #2853
2854	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #2854
2855	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #2855
2856	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #2856
2857	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #2857
2858	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #2858
2859	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #2859
2860	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #2860
2861	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #2861
2862	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #2862
2863	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #2863
2864	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #2864
2865	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #2865
2866	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #2866
2867	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #2867
2868	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #2868
2869	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #2869
2870	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #2870
2871	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #2871
2872	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #2872
2873	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #2873
2874	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #2874
2875	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #2875
2876	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #2876
2877	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #2877
2878	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #2878
2879	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #2879
2880	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #2880
2881	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #2881
2882	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #2882
2883	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #2883
2884	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #2884
2885	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #2885
2886	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #2886
2887	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #2887
2888	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #2888
2889	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #2889
2890	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #2890
2891	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #2891
2892	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #2892
2893	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #2893
2894	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #2894
2895	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #2895
2896	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #2896
2897	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #2897
2898	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #2898
2899	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #2899
2900	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #2900
2901	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #2901
2902	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #2902
2903	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #2903
2904	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #2904
2905	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #2905
2906	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #2906
2907	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #2907
2908	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #2908
2909	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #2909
2910	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #2910
2911	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #2911
2912	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #2912
2913	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #2913
2914	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #2914
2915	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #2915
2916	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #2916
2917	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #2917
2918	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #2918
2919	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #2919
2920	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #2920
2921	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #2921
2922	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #2922
2923	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #2923
2924	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #2924
2925	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #2925
2926	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #2926
2927	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #2927
2928	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #2928
2929	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #2929
2930	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #2930
2931	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #2931
2932	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #2932
2933	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #2933
2934	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #2934
2935	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #2935
2936	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #2936
2937	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #2937
2938	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #2938
2939	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #2939
2940	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #2940
2941	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #2941
2942	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #2942
2943	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #2943
2944	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #2944
2945	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #2945
2946	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #2946
2947	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #2947
2948	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #2948
2949	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #2949
2950	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #2950
2951	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #2951
2952	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #2952
2953	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #2953
2954	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #2954
2955	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #2955
2956	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #2956
2957	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #2957
2958	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #2958
2959	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #2959
2960	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #2960
2961	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #2961
2962	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #2962
2963	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #2963
2964	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #2964
2965	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #2965
2966	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #2966
2967	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #2967
2968	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #2968
2969	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #2969
2970	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #2970
2971	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #2971
2972	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #2972
2973	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #2973
2974	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #2974
2975	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #2975
2976	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #2976
2977	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #2977
2978	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #2978
2979	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #2979
2980	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #2980
2981	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #2981
2982	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #2982
2983	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #2983
2984	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #2984
2985	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #2985
2986	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #2986
2987	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #2987
2988	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #2988
2989	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #2989
2990	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #2990
2991	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #2991
2992	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #2992
2993	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #2993
2994	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #2994
2995	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #2995
2996	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #2996
2997	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #2997
2998	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #2998
2999	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #2999
3000	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #3000
3001	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #3001
3002	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #3002
3003	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #3003
3004	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #3004
3005	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #3005
3006	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #3006
3007	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #3007
3008	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #3008
3009	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #3009
3010	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #3010
3011	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #3011
3012	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #3012
3013	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #3013
3014	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #3014
3015	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #3015
3016	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #3016
3017	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #3017
3018	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #3018
3019	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #3019
3020	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #3020
3021	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #3021
3022	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #3022
3023	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #3023
3024	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #3024
3025	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #3025
3026	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #3026
3027	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #3027
3028	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #3028
3029	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #3029
3030	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #3030
3031	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #3031
3032	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #3032
3033	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #3033
3034	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #3034
3035	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #3035
3036	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #3036
3037	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #3037
3038	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #3038
3039	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #3039
3040	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #3040
3041	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #3041
3042	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #3042
3043	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #3043
3044	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #3044
3045	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #3045
3046	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #3046
3047	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #3047
3048	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #3048
3049	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #3049
3050	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #3050
3051	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #3051
3052	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #3052
3053	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #3053
3054	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #3054
3055	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #3055
3056	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #3056
3057	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #3057
3058	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #3058
3059	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #3059
3060	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #3060
3061	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #3061
3062	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #3062
3063	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #3063
3064	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #3064
3065	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #3065
3066	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #3066
3067	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #3067
3068	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #3068
3069	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #3069
3070	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #3070
3071	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #3071
3072	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #3072
3073	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #3073
3074	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #3074
3075	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #3075
3076	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #3076
3077	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #3077
3078	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #3078
3079	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #3079
3080	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #3080
3081	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #3081
3082	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #3082
3083	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #3083
3084	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #3084
3085	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #3085
3086	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #3086
3087	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #3087
3088	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #3088
3089	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #3089
3090	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #3090
3091	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #3091
3092	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #3092
3093	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #3093
3094	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #3094
3095	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #3095
3096	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #3096
3097	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #3097
3098	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #3098
3099	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #3099
3100	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #3100
3101	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #3101
3102	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #3102
3103	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #3103
3104	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #3104
3105	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #3105
3106	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #3106
3107	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #3107
3108	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #3108
3109	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #3109
3110	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #3110
3111	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #3111
3112	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #3112
3113	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #3113
3114	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #3114
3115	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #3115
3116	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #3116
3117	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #3117
3118	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #3118
3119	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #3119
3120	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #3120
3121	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #3121
3122	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #3122
3123	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #3123
3124	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #3124
3125	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #3125
3126	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #3126
3127	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #3127
3128	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #3128
3129	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #3129
3130	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #3130
3131	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #3131
3132	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #3132
3133	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #3133
3134	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #3134
3135	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #3135
3136	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #3136
3137	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #3137
3138	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #3138
3139	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #3139
3140	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #3140
3141	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #3141
3142	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #3142
3143	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #3143
3144	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #3144
3145	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #3145
3146	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #3146
3147	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #3147
3148	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #3148
3149	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #3149
3150	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #3150
3151	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #3151
3152	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #3152
3153	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #3153
3154	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #3154
3155	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #3155
3156	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #3156
3157	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #3157
3158	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #3158
3159	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #3159
3160	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #3160
3161	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #3161
3162	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #3162
3163	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #3163
3164	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #3164
3165	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #3165
3166	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #3166
3167	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #3167
3168	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #3168
3169	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #3169
3170	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #3170
3171	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #3171
3172	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #3172
3173	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #3173
3174	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #3174
3175	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #3175
3176	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #3176
3177	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #3177
3178	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #3178
3179	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #3179
3180	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #3180
3181	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #3181
3182	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #3182
3183	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #3183
3184	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #3184
3185	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #3185
3186	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #3186
3187	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #3187
3188	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #3188
3189	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #3189
3190	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #3190
3191	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #3191
3192	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #3192
3193	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #3193
3194	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #3194
3195	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #3195
3196	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #3196
3197	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #3197
3198	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #3198
3199	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #3199
3200	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #3200
3201	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #3201
3202	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #3202
3203	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #3203
3204	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #3204
3205	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #3205
3206	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #3206
3207	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #3207
3208	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #3208
3209	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #3209
3210	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #3210
3211	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #3211
3212	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #3212
3213	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #3213
3214	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #3214
3215	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #3215
3216	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #3216
3217	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #3217
3218	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #3218
3219	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #3219
3220	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #3220
3221	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #3221
3222	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #3222
3223	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #3223
3224	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #3224
3225	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #3225
3226	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #3226
3227	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #3227
3228	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #3228
3229	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #3229
3230	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #3230
3231	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #3231
3232	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #3232
3233	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #3233
3234	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #3234
3235	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #3235
3236	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #3236
3237	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #3237
3238	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #3238
3239	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #3239
3240	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #3240
3241	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #3241
3242	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #3242
3243	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #3243
3244	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #3244
3245	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #3245
3246	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #3246
3247	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #3247
3248	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #3248
3249	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #3249
3250	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #3250
3251	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #3251
3252	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #3252
3253	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #3253
3254	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #3254
3255	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #3255
3256	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #3256
3257	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #3257
3258	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #3258
3259	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #3259
3260	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #3260
3261	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #3261
3262	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #3262
3263	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #3263
3264	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #3264
3265	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #3265
3266	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #3266
3267	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #3267
3268	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #3268
3269	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #3269
3270	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #3270
3271	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #3271
3272	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #3272
3273	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #3273
3274	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #3274
3275	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #3275
3276	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #3276
3277	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #3277
3278	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #3278
3279	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #3279
3280	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #3280
3281	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #3281
3282	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #3282
3283	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #3283
3284	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #3284
3285	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #3285
3286	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #3286
3287	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #3287
3288	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #3288
3289	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #3289
3290	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #3290
3291	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #3291
3292	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #3292
3293	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #3293
3294	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #3294
3295	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #3295
3296	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #3296
3297	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #3297
3298	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #3298
3299	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #3299
3300	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #3300
3301	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #3301
3302	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #3302
3303	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #3303
3304	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #3304
3305	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #3305
3306	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #3306
3307	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #3307
3308	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #3308
3309	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #3309
3310	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #3310
3311	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #3311
3312	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #3312
3313	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #3313
3314	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #3314
3315	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #3315
3316	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #3316
3317	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #3317
3318	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #3318
3319	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #3319
3320	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #3320
3321	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #3321
3322	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #3322
3323	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #3323
3324	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #3324
3325	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #3325
3326	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #3326
3327	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #3327
3328	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #3328
3329	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #3329
3330	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #3330
3331	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #3331
3332	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #3332
3333	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #3333
3334	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #3334
3335	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #3335
3336	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #3336
3337	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #3337
3338	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #3338
3339	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #3339
3340	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #3340
3341	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #3341
3342	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #3342
3343	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #3343
3344	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #3344
3345	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #3345
3346	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #3346
3347	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #3347
3348	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #3348
3349	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #3349
3350	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #3350
3351	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #3351
3352	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #3352
3353	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #3353
3354	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #3354
3355	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #3355
3356	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #3356
3357	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #3357
3358	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #3358
3359	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #3359
3360	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #3360
3361	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #3361
3362	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #3362
3363	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #3363
3364	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #3364
3365	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #3365
3366	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #3366
3367	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #3367
3368	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #3368
3369	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #3369
3370	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #3370
3371	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #3371
3372	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #3372
3373	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #3373
3374	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #3374
3375	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #3375
3376	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #3376
3377	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #3377
3378	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #3378
3379	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #3379
3380	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #3380
3381	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #3381
3382	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #3382
3383	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #3383
3384	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #3384
3385	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #3385
3386	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #3386
3387	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #3387
3388	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #3388
3389	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #3389
3390	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #3390
3391	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #3391
3392	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #3392
3393	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #3393
3394	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #3394
3395	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #3395
3396	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #3396
3397	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #3397
3398	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #3398
3399	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #3399
3400	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #3400
3401	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #3401
3402	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #3402
3403	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #3403
3404	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #3404
3405	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #3405
3406	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #3406
3407	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #3407
3408	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #3408
3409	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #3409
3410	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #3410
3411	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #3411
3412	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #3412
3413	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #3413
3414	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #3414
3415	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #3415
3416	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #3416
3417	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #3417
3418	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #3418
3419	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #3419
3420	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #3420
3421	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #3421
3422	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #3422
3423	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #3423
3424	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #3424
3425	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #3425
3426	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #3426
3427	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #3427
3428	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #3428
3429	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #3429
3430	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #3430
3431	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #3431
3432	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #3432
3433	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #3433
3434	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #3434
3435	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #3435
3436	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #3436
3437	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #3437
3438	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #3438
3439	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #3439
3440	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #3440
3441	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #3441
3442	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #3442
3443	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #3443
3444	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #3444
3445	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #3445
3446	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #3446
3447	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #3447
3448	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #3448
3449	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #3449
3450	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #3450
3451	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #3451
3452	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #3452
3453	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #3453
3454	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #3454
3455	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #3455
3456	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #3456
3457	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #3457
3458	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #3458
3459	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #3459
3460	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #3460
3461	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #3461
3462	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #3462
3463	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #3463
3464	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #3464
3465	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #3465
3466	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #3466
3467	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #3467
3468	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #3468
3469	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #3469
3470	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #3470
3471	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #3471
3472	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #3472
3473	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #3473
3474	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #3474
3475	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #3475
3476	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #3476
3477	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #3477
3478	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #3478
3479	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #3479
3480	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #3480
3481	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #3481
3482	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #3482
3483	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #3483
3484	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #3484
3485	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #3485
3486	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #3486
3487	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #3487
3488	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #3488
3489	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #3489
3490	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #3490
3491	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #3491
3492	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #3492
3493	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #3493
3494	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #3494
3495	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #3495
3496	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #3496
3497	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #3497
3498	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #3498
3499	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #3499
3500	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #3500
3501	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #3501
3502	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #3502
3503	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #3503
3504	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #3504
3505	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #3505
3506	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #3506
3507	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #3507
3508	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #3508
3509	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #3509
3510	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #3510
3511	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #3511
3512	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #3512
3513	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #3513
3514	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #3514
3515	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #3515
3516	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #3516
3517	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #3517
3518	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #3518
3519	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #3519
3520	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #3520
3521	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #3521
3522	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #3522
3523	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #3523
3524	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #3524
3525	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #3525
3526	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #3526
3527	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #3527
3528	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #3528
3529	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #3529
3530	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #3530
3531	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #3531
3532	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #3532
3533	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #3533
3534	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #3534
3535	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #3535
3536	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #3536
3537	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #3537
3538	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #3538
3539	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #3539
3540	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #3540
3541	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #3541
3542	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #3542
3543	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #3543
3544	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #3544
3545	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #3545
3546	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #3546
3547	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #3547
3548	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #3548
3549	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #3549
3550	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #3550
3551	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #3551
3552	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #3552
3553	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #3553
3554	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #3554
3555	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #3555
3556	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #3556
3557	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #3557
3558	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #3558
3559	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #3559
3560	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #3560
3561	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #3561
3562	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #3562
3563	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #3563
3564	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #3564
3565	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #3565
3566	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #3566
3567	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #3567
3568	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #3568
3569	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #3569
3570	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #3570
3571	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #3571
3572	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #3572
3573	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #3573
3574	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #3574
3575	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #3575
3576	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #3576
3577	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #3577
3578	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #3578
3579	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #3579
3580	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #3580
3581	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #3581
3582	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #3582
3583	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #3583
3584	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #3584
3585	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #3585
3586	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #3586
3587	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #3587
3588	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #3588
3589	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #3589
3590	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #3590
3591	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #3591
3592	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #3592
3593	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #3593
3594	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #3594
3595	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #3595
3596	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #3596
3597	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #3597
3598	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #3598
3599	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #3599
3600	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #3600
3601	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #3601
3602	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #3602
3603	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #3603
3604	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #3604
3605	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #3605
3606	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #3606
3607	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #3607
3608	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #3608
3609	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #3609
3610	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #3610
3611	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #3611
3612	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #3612
3613	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #3613
3614	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #3614
3615	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #3615
3616	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #3616
3617	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #3617
3618	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #3618
3619	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #3619
3620	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #3620
3621	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #3621
3622	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #3622
3623	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #3623
3624	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #3624
3625	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #3625
3626	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #3626
3627	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #3627
3628	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #3628
3629	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #3629
3630	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #3630
3631	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #3631
3632	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #3632
3633	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #3633
3634	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #3634
3635	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #3635
3636	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #3636
3637	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #3637
3638	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #3638
3639	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #3639
3640	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #3640
3641	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #3641
3642	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #3642
3643	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #3643
3644	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #3644
3645	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #3645
3646	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #3646
3647	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #3647
3648	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #3648
3649	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #3649
3650	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #3650
3651	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #3651
3652	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #3652
3653	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #3653
3654	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #3654
3655	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #3655
3656	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #3656
3657	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #3657
3658	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #3658
3659	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #3659
3660	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #3660
3661	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #3661
3662	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #3662
3663	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #3663
3664	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #3664
3665	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #3665
3666	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #3666
3667	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #3667
3668	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #3668
3669	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #3669
3670	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #3670
3671	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #3671
3672	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #3672
3673	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #3673
3674	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #3674
3675	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #3675
3676	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #3676
3677	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #3677
3678	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #3678
3679	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #3679
3680	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #3680
3681	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #3681
3682	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #3682
3683	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #3683
3684	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #3684
3685	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #3685
3686	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #3686
3687	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #3687
3688	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #3688
3689	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #3689
3690	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #3690
3691	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #3691
3692	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #3692
3693	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #3693
3694	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #3694
3695	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #3695
3696	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #3696
3697	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #3697
3698	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #3698
3699	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #3699
3700	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #3700
3701	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #3701
3702	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #3702
3703	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #3703
3704	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #3704
3705	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #3705
3706	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #3706
3707	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #3707
3708	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #3708
3709	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #3709
3710	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #3710
3711	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #3711
3712	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #3712
3713	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #3713
3714	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #3714
3715	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #3715
3716	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #3716
3717	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #3717
3718	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #3718
3719	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #3719
3720	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #3720
3721	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #3721
3722	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #3722
3723	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #3723
3724	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #3724
3725	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #3725
3726	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #3726
3727	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #3727
3728	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #3728
3729	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #3729
3730	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #3730
3731	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #3731
3732	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #3732
3733	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #3733
3734	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #3734
3735	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #3735
3736	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #3736
3737	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #3737
3738	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #3738
3739	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #3739
3740	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #3740
3741	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #3741
3742	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #3742
3743	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #3743
3744	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #3744
3745	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #3745
3746	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #3746
3747	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #3747
3748	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #3748
3749	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #3749
3750	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #3750
3751	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #3751
3752	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #3752
3753	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #3753
3754	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #3754
3755	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #3755
3756	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #3756
3757	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #3757
3758	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #3758
3759	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #3759
3760	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #3760
3761	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #3761
3762	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #3762
3763	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #3763
3764	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #3764
3765	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #3765
3766	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #3766
3767	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #3767
3768	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #3768
3769	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #3769
3770	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #3770
3771	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #3771
3772	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #3772
3773	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #3773
3774	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #3774
3775	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #3775
3776	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #3776
3777	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #3777
3778	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #3778
3779	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #3779
3780	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #3780
3781	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #3781
3782	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #3782
3783	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #3783
3784	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #3784
3785	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #3785
3786	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #3786
3787	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #3787
3788	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #3788
3789	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #3789
3790	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #3790
3791	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #3791
3792	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #3792
3793	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #3793
3794	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #3794
3795	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #3795
3796	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #3796
3797	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #3797
3798	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #3798
3799	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #3799
3800	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #3800
3801	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #3801
3802	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #3802
3803	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #3803
3804	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #3804
3805	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #3805
3806	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #3806
3807	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #3807
3808	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #3808
3809	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #3809
3810	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #3810
3811	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #3811
3812	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #3812
3813	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #3813
3814	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #3814
3815	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #3815
3816	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #3816
3817	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #3817
3818	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #3818
3819	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #3819
3820	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #3820
3821	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #3821
3822	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #3822
3823	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #3823
3824	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #3824
3825	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #3825
3826	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #3826
3827	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #3827
3828	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #3828
3829	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #3829
3830	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #3830
3831	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #3831
3832	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #3832
3833	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #3833
3834	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #3834
3835	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #3835
3836	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #3836
3837	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #3837
3838	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #3838
3839	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #3839
3840	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #3840
3841	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #3841
3842	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #3842
3843	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #3843
3844	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #3844
3845	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #3845
3846	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #3846
3847	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #3847
3848	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #3848
3849	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #3849
3850	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #3850
3851	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #3851
3852	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #3852
3853	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #3853
3854	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #3854
3855	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #3855
3856	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #3856
3857	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #3857
3858	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #3858
3859	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #3859
3860	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #3860
3861	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #3861
3862	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #3862
3863	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #3863
3864	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #3864
3865	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #3865
3866	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #3866
3867	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #3867
3868	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #3868
3869	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #3869
3870	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #3870
3871	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #3871
3872	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #3872
3873	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #3873
3874	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #3874
3875	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #3875
3876	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #3876
3877	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #3877
3878	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #3878
3879	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #3879
3880	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #3880
3881	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #3881
3882	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #3882
3883	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #3883
3884	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #3884
3885	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #3885
3886	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #3886
3887	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #3887
3888	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #3888
3889	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #3889
3890	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #3890
3891	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #3891
3892	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #3892
3893	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #3893
3894	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #3894
3895	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #3895
3896	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #3896
3897	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #3897
3898	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #3898
3899	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #3899
3900	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #3900
3901	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #3901
3902	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #3902
3903	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #3903
3904	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #3904
3905	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #3905
3906	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #3906
3907	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #3907
3908	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #3908
3909	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #3909
3910	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #3910
3911	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #3911
3912	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #3912
3913	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #3913
3914	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #3914
3915	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #3915
3916	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #3916
3917	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #3917
3918	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #3918
3919	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #3919
3920	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #3920
3921	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #3921
3922	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #3922
3923	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #3923
3924	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #3924
3925	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #3925
3926	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #3926
3927	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #3927
3928	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #3928
3929	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #3929
3930	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #3930
3931	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #3931
3932	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #3932
3933	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #3933
3934	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #3934
3935	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #3935
3936	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #3936
3937	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #3937
3938	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #3938
3939	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #3939
3940	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #3940
3941	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #3941
3942	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #3942
3943	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #3943
3944	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #3944
3945	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #3945
3946	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #3946
3947	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #3947
3948	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #3948
3949	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #3949
3950	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #3950
3951	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #3951
3952	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #3952
3953	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #3953
3954	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #3954
3955	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #3955
3956	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #3956
3957	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #3957
3958	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #3958
3959	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #3959
3960	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #3960
3961	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #3961
3962	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #3962
3963	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #3963
3964	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #3964
3965	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #3965
3966	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #3966
3967	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #3967
3968	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #3968
3969	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #3969
3970	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #3970
3971	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #3971
3972	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #3972
3973	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #3973
3974	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #3974
3975	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #3975
3976	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #3976
3977	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #3977
3978	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #3978
3979	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #3979
3980	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #3980
3981	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #3981
3982	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #3982
3983	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #3983
3984	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #3984
3985	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #3985
3986	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #3986
3987	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #3987
3988	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #3988
3989	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #3989
3990	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #3990
3991	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #3991
3992	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #3992
3993	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #3993
3994	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #3994
3995	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #3995
3996	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #3996
3997	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #3997
3998	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #3998
3999	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #3999
4000	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #4000
4001	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #4001
4002	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #4002
4003	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #4003
4004	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #4004
4005	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #4005
4006	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #4006
4007	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #4007
4008	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #4008
4009	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #4009
4010	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #4010
4011	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #4011
4012	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #4012
4013	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #4013
4014	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #4014
4015	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #4015
4016	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #4016
4017	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #4017
4018	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #4018
4019	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #4019
4020	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #4020
4021	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #4021
4022	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #4022
4023	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #4023
4024	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #4024
4025	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #4025
4026	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #4026
4027	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #4027
4028	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #4028
4029	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #4029
4030	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #4030
4031	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #4031
4032	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #4032
4033	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #4033
4034	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #4034
4035	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #4035
4036	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #4036
4037	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #4037
4038	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #4038
4039	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #4039
4040	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #4040
4041	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #4041
4042	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #4042
4043	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #4043
4044	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #4044
4045	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #4045
4046	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #4046
4047	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #4047
4048	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #4048
4049	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #4049
4050	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #4050
4051	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #4051
4052	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #4052
4053	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #4053
4054	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #4054
4055	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #4055
4056	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #4056
4057	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #4057
4058	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #4058
4059	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #4059
4060	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #4060
4061	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #4061
4062	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #4062
4063	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #4063
4064	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #4064
4065	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #4065
4066	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #4066
4067	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #4067
4068	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #4068
4069	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #4069
4070	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #4070
4071	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #4071
4072	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #4072
4073	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #4073
4074	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #4074
4075	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #4075
4076	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #4076
4077	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #4077
4078	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #4078
4079	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #4079
4080	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #4080
4081	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #4081
4082	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #4082
4083	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #4083
4084	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #4084
4085	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #4085
4086	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #4086
4087	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #4087
4088	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #4088
4089	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #4089
4090	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #4090
4091	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #4091
4092	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #4092
4093	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #4093
4094	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #4094
4095	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #4095
4096	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #4096
4097	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #4097
4098	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #4098
4099	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #4099
4100	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #4100
4101	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #4101
4102	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #4102
4103	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #4103
4104	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #4104
4105	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #4105
4106	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #4106
4107	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #4107
4108	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #4108
4109	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #4109
4110	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #4110
4111	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #4111
4112	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #4112
4113	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #4113
4114	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #4114
4115	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #4115
4116	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #4116
4117	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #4117
4118	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #4118
4119	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #4119
4120	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #4120
4121	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #4121
4122	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #4122
4123	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #4123
4124	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #4124
4125	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #4125
4126	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #4126
4127	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #4127
4128	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #4128
4129	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #4129
4130	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #4130
4131	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #4131
4132	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #4132
4133	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #4133
4134	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #4134
4135	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #4135
4136	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #4136
4137	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #4137
4138	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #4138
4139	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #4139
4140	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #4140
4141	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #4141
4142	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #4142
4143	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #4143
4144	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #4144
4145	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #4145
4146	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #4146
4147	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #4147
4148	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #4148
4149	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #4149
4150	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #4150
4151	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #4151
4152	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #4152
4153	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #4153
4154	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #4154
4155	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #4155
4156	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #4156
4157	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #4157
4158	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #4158
4159	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #4159
4160	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #4160
4161	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #4161
4162	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #4162
4163	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #4163
4164	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #4164
4165	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #4165
4166	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #4166
4167	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #4167
4168	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #4168
4169	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #4169
4170	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #4170
4171	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #4171
4172	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #4172
4173	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #4173
4174	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #4174
4175	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #4175
4176	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #4176
4177	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #4177
4178	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #4178
4179	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #4179
4180	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #4180
4181	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #4181
4182	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #4182
4183	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #4183
4184	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #4184
4185	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #4185
4186	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #4186
4187	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #4187
4188	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #4188
4189	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #4189
4190	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #4190
4191	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #4191
4192	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #4192
4193	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #4193
4194	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #4194
4195	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #4195
4196	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #4196
4197	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #4197
4198	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #4198
4199	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #4199
4200	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #4200
4201	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #4201
4202	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #4202
4203	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #4203
4204	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #4204
4205	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #4205
4206	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #4206
4207	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #4207
4208	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #4208
4209	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #4209
4210	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #4210
4211	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #4211
4212	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #4212
4213	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #4213
4214	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #4214
4215	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #4215
4216	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #4216
4217	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #4217
4218	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #4218
4219	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #4219
4220	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #4220
4221	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #4221
4222	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #4222
4223	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #4223
4224	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #4224
4225	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #4225
4226	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #4226
4227	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #4227
4228	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #4228
4229	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #4229
4230	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #4230
4231	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #4231
4232	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #4232
4233	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #4233
4234	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #4234
4235	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #4235
4236	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #4236
4237	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #4237
4238	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #4238
4239	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #4239
4240	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #4240
4241	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #4241
4242	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #4242
4243	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #4243
4244	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #4244
4245	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #4245
4246	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #4246
4247	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #4247
4248	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #4248
4249	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #4249
4250	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #4250
4251	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #4251
4252	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #4252
4253	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #4253
4254	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #4254
4255	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #4255
4256	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #4256
4257	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #4257
4258	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #4258
4259	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #4259
4260	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #4260
4261	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #4261
4262	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #4262
4263	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #4263
4264	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #4264
4265	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #4265
4266	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #4266
4267	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #4267
4268	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #4268
4269	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #4269
4270	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #4270
4271	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #4271
4272	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #4272
4273	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #4273
4274	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #4274
4275	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #4275
4276	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #4276
4277	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #4277
4278	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #4278
4279	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #4279
4280	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #4280
4281	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #4281
4282	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #4282
4283	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #4283
4284	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #4284
4285	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #4285
4286	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #4286
4287	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #4287
4288	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #4288
4289	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #4289
4290	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #4290
4291	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #4291
4292	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #4292
4293	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #4293
4294	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #4294
4295	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #4295
4296	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #4296
4297	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #4297
4298	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #4298
4299	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #4299
4300	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #4300
4301	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #4301
4302	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #4302
4303	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #4303
4304	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #4304
4305	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #4305
4306	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #4306
4307	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #4307
4308	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #4308
4309	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #4309
4310	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #4310
4311	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #4311
4312	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #4312
4313	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #4313
4314	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #4314
4315	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #4315
4316	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #4316
4317	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #4317
4318	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #4318
4319	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #4319
4320	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #4320
4321	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #4321
4322	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #4322
4323	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #4323
4324	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #4324
4325	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #4325
4326	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #4326
4327	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #4327
4328	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #4328
4329	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #4329
4330	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #4330
4331	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #4331
4332	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #4332
4333	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #4333
4334	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #4334
4335	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #4335
4336	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #4336
4337	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #4337
4338	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #4338
4339	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #4339
4340	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #4340
4341	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #4341
4342	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #4342
4343	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #4343
4344	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #4344
4345	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #4345
4346	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #4346
4347	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #4347
4348	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #4348
4349	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #4349
4350	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #4350
4351	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #4351
4352	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #4352
4353	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #4353
4354	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #4354
4355	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #4355
4356	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #4356
4357	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #4357
4358	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #4358
4359	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #4359
4360	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #4360
4361	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #4361
4362	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #4362
4363	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #4363
4364	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #4364
4365	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #4365
4366	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #4366
4367	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #4367
4368	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #4368
4369	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #4369
4370	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #4370
4371	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #4371
4372	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #4372
4373	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #4373
4374	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #4374
4375	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #4375
4376	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #4376
4377	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #4377
4378	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #4378
4379	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #4379
4380	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #4380
4381	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #4381
4382	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #4382
4383	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #4383
4384	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #4384
4385	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #4385
4386	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #4386
4387	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #4387
4388	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #4388
4389	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #4389
4390	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #4390
4391	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #4391
4392	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #4392
4393	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #4393
4394	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #4394
4395	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #4395
4396	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #4396
4397	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #4397
4398	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #4398
4399	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #4399
4400	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #4400
4401	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #4401
4402	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #4402
4403	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #4403
4404	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #4404
4405	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #4405
4406	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #4406
4407	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #4407
4408	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #4408
4409	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #4409
4410	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #4410
4411	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #4411
4412	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #4412
4413	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #4413
4414	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #4414
4415	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #4415
4416	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #4416
4417	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #4417
4418	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #4418
4419	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #4419
4420	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #4420
4421	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #4421
4422	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #4422
4423	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #4423
4424	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #4424
4425	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #4425
4426	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #4426
4427	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #4427
4428	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #4428
4429	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #4429
4430	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #4430
4431	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #4431
4432	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #4432
4433	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #4433
4434	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #4434
4435	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #4435
4436	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #4436
4437	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #4437
4438	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #4438
4439	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #4439
4440	1	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #4440
4441	2	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #4441
4442	3	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #4442
4443	4	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #4443
4444	1	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #4444
4445	2	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #4445
4446	3	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #4446
4447	4	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #4447
4448	1	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #4448
4449	2	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #4449
4450	3	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #4450
4451	4	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #4451
4452	1	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #4452
4453	2	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #4453
4454	3	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #4454
4455	4	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #4455
4456	1	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #4456
4457	2	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #4457
4458	3	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #4458
4459	4	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #4459
4460	1	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #4460
4461	2	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #4461
4462	3	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #4462
4463	4	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #4463
4464	1	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #4464
4465	2	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #4465
4466	3	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #4466
4467	4	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #4467
4468	1	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #4468
4469	2	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #4469
4470	3	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #4470
4471	4	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #4471
4472	1	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #4472
4473	2	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #4473
4474	3	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #4474
4475	4	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #4475
4476	1	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #4476
4477	2	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #4477
4478	3	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #4478
4479	4	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #4479
4480	1	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #4480
4481	2	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #4481
4482	3	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #4482
4483	4	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #4483
4484	1	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #4484
4485	2	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #4485
4486	3	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #4486
4487	4	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #4487
4488	1	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #4488
4489	2	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #4489
4490	3	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #4490
4491	4	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #4491
4492	1	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #4492
4493	2	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #4493
4494	3	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #4494
4495	4	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #4495
4496	1	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #4496
4497	2	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #4497
4498	3	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #4498
4499	4	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #4499
4500	1	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #4500
4501	2	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #4501
4502	3	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #4502
4503	4	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #4503
4504	1	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #4504
4505	2	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #4505
4506	3	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #4506
4507	4	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #4507
4508	1	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #4508
4509	2	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #4509
4510	3	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #4510
4511	4	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #4511
4512	1	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #4512
4513	2	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #4513
4514	3	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #4514
4515	4	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #4515
4516	1	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #4516
4517	2	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #4517
4518	3	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #4518
4519	4	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #4519
4520	1	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #4520
4521	2	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #4521
4522	3	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #4522
4523	4	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #4523
4524	1	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #4524
4525	2	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #4525
4526	3	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #4526
4527	4	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #4527
4528	1	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #4528
4529	2	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #4529
4530	3	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #4530
4531	4	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #4531
4532	1	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #4532
4533	2	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #4533
4534	3	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #4534
4535	4	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #4535
4536	1	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #4536
4537	2	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #4537
4538	3	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #4538
4539	4	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #4539
4540	1	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #4540
4541	2	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #4541
4542	3	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #4542
4543	4	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #4543
4544	1	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #4544
4545	2	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #4545
4546	3	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #4546
4547	4	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #4547
4548	1	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #4548
4549	2	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #4549
4550	3	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #4550
4551	4	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #4551
4552	1	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #4552
4553	2	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #4553
4554	3	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #4554
4555	4	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #4555
4556	1	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #4556
4557	2	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #4557
4558	3	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #4558
4559	4	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #4559
4560	1	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #4560
4561	2	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #4561
4562	3	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #4562
4563	4	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #4563
4564	1	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #4564
4565	2	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #4565
4566	3	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #4566
4567	4	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #4567
4568	1	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #4568
4569	2	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #4569
4570	3	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #4570
4571	4	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #4571
4572	1	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #4572
4573	2	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #4573
4574	3	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #4574
4575	4	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #4575
4576	1	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #4576
4577	2	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #4577
4578	3	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #4578
4579	4	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #4579
4580	1	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #4580
4581	2	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #4581
4582	3	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #4582
4583	4	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #4583
4584	1	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #4584
4585	2	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #4585
4586	3	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #4586
4587	4	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #4587
4588	1	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #4588
4589	2	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #4589
4590	3	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #4590
4591	4	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #4591
4592	1	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #4592
4593	2	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #4593
4594	3	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #4594
4595	4	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #4595
4596	1	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #4596
4597	2	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #4597
4598	3	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #4598
4599	4	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #4599
4600	1	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #4600
4601	2	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #4601
4602	3	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #4602
4603	4	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #4603
4604	1	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #4604
4605	2	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #4605
4606	3	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #4606
4607	4	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #4607
4608	1	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #4608
4609	2	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #4609
4610	3	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #4610
4611	4	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #4611
4612	1	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #4612
4613	2	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #4613
4614	3	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #4614
4615	4	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #4615
4616	1	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #4616
4617	2	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #4617
4618	3	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #4618
4619	4	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #4619
4620	1	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #4620
4621	2	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #4621
4622	3	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #4622
4623	4	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #4623
4624	1	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #4624
4625	2	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #4625
4626	3	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #4626
4627	4	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #4627
4628	1	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #4628
4629	2	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #4629
4630	3	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #4630
4631	4	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #4631
4632	1	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #4632
4633	2	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #4633
4634	3	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #4634
4635	4	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #4635
4636	1	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #4636
4637	2	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #4637
4638	3	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #4638
4639	4	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #4639
4640	1	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #4640
4641	2	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #4641
4642	3	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #4642
4643	4	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #4643
4644	1	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #4644
4645	2	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #4645
4646	3	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #4646
4647	4	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #4647
4648	1	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #4648
4649	2	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #4649
4650	3	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #4650
4651	4	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #4651
4652	1	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #4652
4653	2	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #4653
4654	3	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #4654
4655	4	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #4655
4656	1	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #4656
4657	2	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #4657
4658	3	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #4658
4659	4	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #4659
4660	1	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #4660
4661	2	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #4661
4662	3	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #4662
4663	4	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #4663
4664	1	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #4664
4665	2	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #4665
4666	3	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #4666
4667	4	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #4667
4668	1	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #4668
4669	2	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #4669
4670	3	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #4670
4671	4	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #4671
4672	1	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #4672
4673	2	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #4673
4674	3	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #4674
4675	4	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #4675
4676	1	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #4676
4677	2	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #4677
4678	3	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #4678
4679	4	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #4679
4680	1	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #4680
4681	2	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #4681
4682	3	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #4682
4683	4	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #4683
4684	1	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #4684
4685	2	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #4685
4686	3	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #4686
4687	4	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #4687
4688	1	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #4688
4689	2	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #4689
4690	3	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #4690
4691	4	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #4691
4692	1	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #4692
4693	2	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #4693
4694	3	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #4694
4695	4	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #4695
4696	1	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #4696
4697	2	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #4697
4698	3	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #4698
4699	4	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #4699
4700	1	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #4700
4701	2	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #4701
4702	3	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #4702
4703	4	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #4703
4704	1	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #4704
4705	2	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #4705
4706	3	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #4706
4707	4	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #4707
4708	1	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #4708
4709	2	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #4709
4710	3	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #4710
4711	4	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #4711
4712	1	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #4712
4713	2	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #4713
4714	3	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #4714
4715	4	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #4715
4716	1	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #4716
4717	2	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #4717
4718	3	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #4718
4719	4	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #4719
4720	1	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #4720
4721	2	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #4721
4722	3	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #4722
4723	4	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #4723
4724	1	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #4724
4725	2	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #4725
4726	3	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #4726
4727	4	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #4727
4728	1	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #4728
4729	2	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #4729
4730	3	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #4730
4731	4	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #4731
4732	1	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #4732
4733	2	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #4733
4734	3	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #4734
4735	4	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #4735
4736	1	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #4736
4737	2	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #4737
4738	3	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #4738
4739	4	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #4739
4740	1	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #4740
4741	2	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #4741
4742	3	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #4742
4743	4	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #4743
4744	1	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #4744
4745	2	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #4745
4746	3	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #4746
4747	4	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #4747
4748	1	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #4748
4749	2	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #4749
4750	3	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #4750
4751	4	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #4751
4752	1	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #4752
4753	2	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #4753
4754	3	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #4754
4755	4	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #4755
4756	1	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #4756
4757	2	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #4757
4758	3	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #4758
4759	4	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #4759
4760	1	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #4760
4761	2	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #4761
4762	3	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #4762
4763	4	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #4763
4764	1	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #4764
4765	2	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #4765
4766	3	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #4766
4767	4	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #4767
4768	1	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #4768
4769	2	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #4769
4770	3	1	2	TARIK	50000.00	2026-05-31	Mutasi historis sintetis #4770
4771	4	2	2	SETOR	100000.00	2026-06-01	Mutasi historis sintetis #4771
4772	1	1	2	SETOR	150000.00	2026-06-02	Mutasi historis sintetis #4772
4773	2	2	2	SETOR	200000.00	2026-06-03	Mutasi historis sintetis #4773
4774	3	1	2	SETOR	250000.00	2026-06-04	Mutasi historis sintetis #4774
4775	4	2	2	TARIK	300000.00	2026-06-05	Mutasi historis sintetis #4775
4776	1	1	2	SETOR	350000.00	2026-06-06	Mutasi historis sintetis #4776
4777	2	2	2	SETOR	400000.00	2026-06-07	Mutasi historis sintetis #4777
4778	3	1	2	SETOR	450000.00	2026-06-08	Mutasi historis sintetis #4778
4779	4	2	2	SETOR	500000.00	2026-06-09	Mutasi historis sintetis #4779
4780	1	1	2	TARIK	50000.00	2026-06-10	Mutasi historis sintetis #4780
4781	2	2	2	SETOR	100000.00	2026-06-11	Mutasi historis sintetis #4781
4782	3	1	2	SETOR	150000.00	2026-06-12	Mutasi historis sintetis #4782
4783	4	2	2	SETOR	200000.00	2026-06-13	Mutasi historis sintetis #4783
4784	1	1	2	SETOR	250000.00	2026-06-14	Mutasi historis sintetis #4784
4785	2	2	2	TARIK	300000.00	2026-06-15	Mutasi historis sintetis #4785
4786	3	1	2	SETOR	350000.00	2026-06-16	Mutasi historis sintetis #4786
4787	4	2	2	SETOR	400000.00	2026-06-17	Mutasi historis sintetis #4787
4788	1	1	2	SETOR	450000.00	2026-06-18	Mutasi historis sintetis #4788
4789	2	2	2	SETOR	500000.00	2026-06-19	Mutasi historis sintetis #4789
4790	3	1	2	TARIK	50000.00	2026-06-20	Mutasi historis sintetis #4790
4791	4	2	2	SETOR	100000.00	2026-06-21	Mutasi historis sintetis #4791
4792	1	1	2	SETOR	150000.00	2026-06-22	Mutasi historis sintetis #4792
4793	2	2	2	SETOR	200000.00	2026-06-23	Mutasi historis sintetis #4793
4794	3	1	2	SETOR	250000.00	2026-06-24	Mutasi historis sintetis #4794
4795	4	2	2	TARIK	300000.00	2026-06-25	Mutasi historis sintetis #4795
4796	1	1	2	SETOR	350000.00	2026-06-26	Mutasi historis sintetis #4796
4797	2	2	2	SETOR	400000.00	2026-06-27	Mutasi historis sintetis #4797
4798	3	1	2	SETOR	450000.00	2026-06-28	Mutasi historis sintetis #4798
4799	4	2	2	SETOR	500000.00	2026-06-29	Mutasi historis sintetis #4799
4800	1	1	2	TARIK	50000.00	2026-06-30	Mutasi historis sintetis #4800
4801	2	2	2	SETOR	100000.00	2026-07-01	Mutasi historis sintetis #4801
4802	3	1	2	SETOR	150000.00	2026-07-02	Mutasi historis sintetis #4802
4803	4	2	2	SETOR	200000.00	2026-07-03	Mutasi historis sintetis #4803
4804	1	1	2	SETOR	250000.00	2026-07-04	Mutasi historis sintetis #4804
4805	2	2	2	TARIK	300000.00	2026-07-05	Mutasi historis sintetis #4805
4806	3	1	2	SETOR	350000.00	2026-07-06	Mutasi historis sintetis #4806
4807	4	2	2	SETOR	400000.00	2026-07-07	Mutasi historis sintetis #4807
4808	1	1	2	SETOR	450000.00	2026-07-08	Mutasi historis sintetis #4808
4809	2	2	2	SETOR	500000.00	2026-07-09	Mutasi historis sintetis #4809
4810	3	1	2	TARIK	50000.00	2026-07-10	Mutasi historis sintetis #4810
4811	4	2	2	SETOR	100000.00	2026-07-11	Mutasi historis sintetis #4811
4812	1	1	2	SETOR	150000.00	2026-07-12	Mutasi historis sintetis #4812
4813	2	2	2	SETOR	200000.00	2026-07-13	Mutasi historis sintetis #4813
4814	3	1	2	SETOR	250000.00	2026-07-14	Mutasi historis sintetis #4814
4815	4	2	2	TARIK	300000.00	2026-07-15	Mutasi historis sintetis #4815
4816	1	1	2	SETOR	350000.00	2026-07-16	Mutasi historis sintetis #4816
4817	2	2	2	SETOR	400000.00	2026-07-17	Mutasi historis sintetis #4817
4818	3	1	2	SETOR	450000.00	2026-07-18	Mutasi historis sintetis #4818
4819	4	2	2	SETOR	500000.00	2026-07-19	Mutasi historis sintetis #4819
4820	1	1	2	TARIK	50000.00	2026-07-20	Mutasi historis sintetis #4820
4821	2	2	2	SETOR	100000.00	2026-07-21	Mutasi historis sintetis #4821
4822	3	1	2	SETOR	150000.00	2026-07-22	Mutasi historis sintetis #4822
4823	4	2	2	SETOR	200000.00	2026-07-23	Mutasi historis sintetis #4823
4824	1	1	2	SETOR	250000.00	2026-07-24	Mutasi historis sintetis #4824
4825	2	2	2	TARIK	300000.00	2026-07-25	Mutasi historis sintetis #4825
4826	3	1	2	SETOR	350000.00	2026-07-26	Mutasi historis sintetis #4826
4827	4	2	2	SETOR	400000.00	2026-07-27	Mutasi historis sintetis #4827
4828	1	1	2	SETOR	450000.00	2026-07-28	Mutasi historis sintetis #4828
4829	2	2	2	SETOR	500000.00	2026-07-29	Mutasi historis sintetis #4829
4830	3	1	2	TARIK	50000.00	2026-07-30	Mutasi historis sintetis #4830
4831	4	2	2	SETOR	100000.00	2026-07-31	Mutasi historis sintetis #4831
4832	1	1	2	SETOR	150000.00	2026-08-01	Mutasi historis sintetis #4832
4833	2	2	2	SETOR	200000.00	2026-08-02	Mutasi historis sintetis #4833
4834	3	1	2	SETOR	250000.00	2026-08-03	Mutasi historis sintetis #4834
4835	4	2	2	TARIK	300000.00	2026-08-04	Mutasi historis sintetis #4835
4836	1	1	2	SETOR	350000.00	2026-08-05	Mutasi historis sintetis #4836
4837	2	2	2	SETOR	400000.00	2026-08-06	Mutasi historis sintetis #4837
4838	3	1	2	SETOR	450000.00	2026-08-07	Mutasi historis sintetis #4838
4839	4	2	2	SETOR	500000.00	2026-08-08	Mutasi historis sintetis #4839
4840	1	1	2	TARIK	50000.00	2026-08-09	Mutasi historis sintetis #4840
4841	2	2	2	SETOR	100000.00	2026-08-10	Mutasi historis sintetis #4841
4842	3	1	2	SETOR	150000.00	2026-08-11	Mutasi historis sintetis #4842
4843	4	2	2	SETOR	200000.00	2026-08-12	Mutasi historis sintetis #4843
4844	1	1	2	SETOR	250000.00	2026-08-13	Mutasi historis sintetis #4844
4845	2	2	2	TARIK	300000.00	2026-08-14	Mutasi historis sintetis #4845
4846	3	1	2	SETOR	350000.00	2026-08-15	Mutasi historis sintetis #4846
4847	4	2	2	SETOR	400000.00	2026-08-16	Mutasi historis sintetis #4847
4848	1	1	2	SETOR	450000.00	2026-08-17	Mutasi historis sintetis #4848
4849	2	2	2	SETOR	500000.00	2026-08-18	Mutasi historis sintetis #4849
4850	3	1	2	TARIK	50000.00	2026-08-19	Mutasi historis sintetis #4850
4851	4	2	2	SETOR	100000.00	2026-08-20	Mutasi historis sintetis #4851
4852	1	1	2	SETOR	150000.00	2026-08-21	Mutasi historis sintetis #4852
4853	2	2	2	SETOR	200000.00	2026-08-22	Mutasi historis sintetis #4853
4854	3	1	2	SETOR	250000.00	2026-08-23	Mutasi historis sintetis #4854
4855	4	2	2	TARIK	300000.00	2026-08-24	Mutasi historis sintetis #4855
4856	1	1	2	SETOR	350000.00	2026-08-25	Mutasi historis sintetis #4856
4857	2	2	2	SETOR	400000.00	2026-08-26	Mutasi historis sintetis #4857
4858	3	1	2	SETOR	450000.00	2026-08-27	Mutasi historis sintetis #4858
4859	4	2	2	SETOR	500000.00	2026-08-28	Mutasi historis sintetis #4859
4860	1	1	2	TARIK	50000.00	2026-08-29	Mutasi historis sintetis #4860
4861	2	2	2	SETOR	100000.00	2026-08-30	Mutasi historis sintetis #4861
4862	3	1	2	SETOR	150000.00	2026-08-31	Mutasi historis sintetis #4862
4863	4	2	2	SETOR	200000.00	2026-09-01	Mutasi historis sintetis #4863
4864	1	1	2	SETOR	250000.00	2026-09-02	Mutasi historis sintetis #4864
4865	2	2	2	TARIK	300000.00	2026-09-03	Mutasi historis sintetis #4865
4866	3	1	2	SETOR	350000.00	2026-09-04	Mutasi historis sintetis #4866
4867	4	2	2	SETOR	400000.00	2026-09-05	Mutasi historis sintetis #4867
4868	1	1	2	SETOR	450000.00	2026-09-06	Mutasi historis sintetis #4868
4869	2	2	2	SETOR	500000.00	2026-09-07	Mutasi historis sintetis #4869
4870	3	1	2	TARIK	50000.00	2026-09-08	Mutasi historis sintetis #4870
4871	4	2	2	SETOR	100000.00	2026-09-09	Mutasi historis sintetis #4871
4872	1	1	2	SETOR	150000.00	2026-09-10	Mutasi historis sintetis #4872
4873	2	2	2	SETOR	200000.00	2026-09-11	Mutasi historis sintetis #4873
4874	3	1	2	SETOR	250000.00	2026-09-12	Mutasi historis sintetis #4874
4875	4	2	2	TARIK	300000.00	2026-09-13	Mutasi historis sintetis #4875
4876	1	1	2	SETOR	350000.00	2026-09-14	Mutasi historis sintetis #4876
4877	2	2	2	SETOR	400000.00	2026-09-15	Mutasi historis sintetis #4877
4878	3	1	2	SETOR	450000.00	2026-09-16	Mutasi historis sintetis #4878
4879	4	2	2	SETOR	500000.00	2026-09-17	Mutasi historis sintetis #4879
4880	1	1	2	TARIK	50000.00	2026-09-18	Mutasi historis sintetis #4880
4881	2	2	2	SETOR	100000.00	2026-09-19	Mutasi historis sintetis #4881
4882	3	1	2	SETOR	150000.00	2026-09-20	Mutasi historis sintetis #4882
4883	4	2	2	SETOR	200000.00	2026-09-21	Mutasi historis sintetis #4883
4884	1	1	2	SETOR	250000.00	2026-09-22	Mutasi historis sintetis #4884
4885	2	2	2	TARIK	300000.00	2026-09-23	Mutasi historis sintetis #4885
4886	3	1	2	SETOR	350000.00	2026-09-24	Mutasi historis sintetis #4886
4887	4	2	2	SETOR	400000.00	2026-09-25	Mutasi historis sintetis #4887
4888	1	1	2	SETOR	450000.00	2026-09-26	Mutasi historis sintetis #4888
4889	2	2	2	SETOR	500000.00	2026-09-27	Mutasi historis sintetis #4889
4890	3	1	2	TARIK	50000.00	2026-09-28	Mutasi historis sintetis #4890
4891	4	2	2	SETOR	100000.00	2026-09-29	Mutasi historis sintetis #4891
4892	1	1	2	SETOR	150000.00	2026-09-30	Mutasi historis sintetis #4892
4893	2	2	2	SETOR	200000.00	2026-10-01	Mutasi historis sintetis #4893
4894	3	1	2	SETOR	250000.00	2026-10-02	Mutasi historis sintetis #4894
4895	4	2	2	TARIK	300000.00	2026-10-03	Mutasi historis sintetis #4895
4896	1	1	2	SETOR	350000.00	2026-10-04	Mutasi historis sintetis #4896
4897	2	2	2	SETOR	400000.00	2026-10-05	Mutasi historis sintetis #4897
4898	3	1	2	SETOR	450000.00	2026-10-06	Mutasi historis sintetis #4898
4899	4	2	2	SETOR	500000.00	2026-10-07	Mutasi historis sintetis #4899
4900	1	1	2	TARIK	50000.00	2026-10-08	Mutasi historis sintetis #4900
4901	2	2	2	SETOR	100000.00	2026-10-09	Mutasi historis sintetis #4901
4902	3	1	2	SETOR	150000.00	2026-10-10	Mutasi historis sintetis #4902
4903	4	2	2	SETOR	200000.00	2026-10-11	Mutasi historis sintetis #4903
4904	1	1	2	SETOR	250000.00	2026-10-12	Mutasi historis sintetis #4904
4905	2	2	2	TARIK	300000.00	2026-10-13	Mutasi historis sintetis #4905
4906	3	1	2	SETOR	350000.00	2026-10-14	Mutasi historis sintetis #4906
4907	4	2	2	SETOR	400000.00	2026-10-15	Mutasi historis sintetis #4907
4908	1	1	2	SETOR	450000.00	2026-10-16	Mutasi historis sintetis #4908
4909	2	2	2	SETOR	500000.00	2026-10-17	Mutasi historis sintetis #4909
4910	3	1	2	TARIK	50000.00	2026-10-18	Mutasi historis sintetis #4910
4911	4	2	2	SETOR	100000.00	2026-10-19	Mutasi historis sintetis #4911
4912	1	1	2	SETOR	150000.00	2026-10-20	Mutasi historis sintetis #4912
4913	2	2	2	SETOR	200000.00	2026-10-21	Mutasi historis sintetis #4913
4914	3	1	2	SETOR	250000.00	2026-10-22	Mutasi historis sintetis #4914
4915	4	2	2	TARIK	300000.00	2026-10-23	Mutasi historis sintetis #4915
4916	1	1	2	SETOR	350000.00	2026-10-24	Mutasi historis sintetis #4916
4917	2	2	2	SETOR	400000.00	2026-10-25	Mutasi historis sintetis #4917
4918	3	1	2	SETOR	450000.00	2026-10-26	Mutasi historis sintetis #4918
4919	4	2	2	SETOR	500000.00	2026-10-27	Mutasi historis sintetis #4919
4920	1	1	2	TARIK	50000.00	2026-10-28	Mutasi historis sintetis #4920
4921	2	2	2	SETOR	100000.00	2026-10-29	Mutasi historis sintetis #4921
4922	3	1	2	SETOR	150000.00	2026-10-30	Mutasi historis sintetis #4922
4923	4	2	2	SETOR	200000.00	2026-10-31	Mutasi historis sintetis #4923
4924	1	1	2	SETOR	250000.00	2026-11-01	Mutasi historis sintetis #4924
4925	2	2	2	TARIK	300000.00	2026-11-02	Mutasi historis sintetis #4925
4926	3	1	2	SETOR	350000.00	2026-11-03	Mutasi historis sintetis #4926
4927	4	2	2	SETOR	400000.00	2026-11-04	Mutasi historis sintetis #4927
4928	1	1	2	SETOR	450000.00	2026-11-05	Mutasi historis sintetis #4928
4929	2	2	2	SETOR	500000.00	2026-11-06	Mutasi historis sintetis #4929
4930	3	1	2	TARIK	50000.00	2026-11-07	Mutasi historis sintetis #4930
4931	4	2	2	SETOR	100000.00	2026-11-08	Mutasi historis sintetis #4931
4932	1	1	2	SETOR	150000.00	2026-11-09	Mutasi historis sintetis #4932
4933	2	2	2	SETOR	200000.00	2026-11-10	Mutasi historis sintetis #4933
4934	3	1	2	SETOR	250000.00	2026-11-11	Mutasi historis sintetis #4934
4935	4	2	2	TARIK	300000.00	2026-11-12	Mutasi historis sintetis #4935
4936	1	1	2	SETOR	350000.00	2026-11-13	Mutasi historis sintetis #4936
4937	2	2	2	SETOR	400000.00	2026-11-14	Mutasi historis sintetis #4937
4938	3	1	2	SETOR	450000.00	2026-11-15	Mutasi historis sintetis #4938
4939	4	2	2	SETOR	500000.00	2026-11-16	Mutasi historis sintetis #4939
4940	1	1	2	TARIK	50000.00	2026-11-17	Mutasi historis sintetis #4940
4941	2	2	2	SETOR	100000.00	2026-11-18	Mutasi historis sintetis #4941
4942	3	1	2	SETOR	150000.00	2026-11-19	Mutasi historis sintetis #4942
4943	4	2	2	SETOR	200000.00	2026-11-20	Mutasi historis sintetis #4943
4944	1	1	2	SETOR	250000.00	2026-11-21	Mutasi historis sintetis #4944
4945	2	2	2	TARIK	300000.00	2026-11-22	Mutasi historis sintetis #4945
4946	3	1	2	SETOR	350000.00	2026-11-23	Mutasi historis sintetis #4946
4947	4	2	2	SETOR	400000.00	2026-11-24	Mutasi historis sintetis #4947
4948	1	1	2	SETOR	450000.00	2026-11-25	Mutasi historis sintetis #4948
4949	2	2	2	SETOR	500000.00	2026-11-26	Mutasi historis sintetis #4949
4950	3	1	2	TARIK	50000.00	2026-01-01	Mutasi historis sintetis #4950
4951	4	2	2	SETOR	100000.00	2026-01-02	Mutasi historis sintetis #4951
4952	1	1	2	SETOR	150000.00	2026-01-03	Mutasi historis sintetis #4952
4953	2	2	2	SETOR	200000.00	2026-01-04	Mutasi historis sintetis #4953
4954	3	1	2	SETOR	250000.00	2026-01-05	Mutasi historis sintetis #4954
4955	4	2	2	TARIK	300000.00	2026-01-06	Mutasi historis sintetis #4955
4956	1	1	2	SETOR	350000.00	2026-01-07	Mutasi historis sintetis #4956
4957	2	2	2	SETOR	400000.00	2026-01-08	Mutasi historis sintetis #4957
4958	3	1	2	SETOR	450000.00	2026-01-09	Mutasi historis sintetis #4958
4959	4	2	2	SETOR	500000.00	2026-01-10	Mutasi historis sintetis #4959
4960	1	1	2	TARIK	50000.00	2026-01-11	Mutasi historis sintetis #4960
4961	2	2	2	SETOR	100000.00	2026-01-12	Mutasi historis sintetis #4961
4962	3	1	2	SETOR	150000.00	2026-01-13	Mutasi historis sintetis #4962
4963	4	2	2	SETOR	200000.00	2026-01-14	Mutasi historis sintetis #4963
4964	1	1	2	SETOR	250000.00	2026-01-15	Mutasi historis sintetis #4964
4965	2	2	2	TARIK	300000.00	2026-01-16	Mutasi historis sintetis #4965
4966	3	1	2	SETOR	350000.00	2026-01-17	Mutasi historis sintetis #4966
4967	4	2	2	SETOR	400000.00	2026-01-18	Mutasi historis sintetis #4967
4968	1	1	2	SETOR	450000.00	2026-01-19	Mutasi historis sintetis #4968
4969	2	2	2	SETOR	500000.00	2026-01-20	Mutasi historis sintetis #4969
4970	3	1	2	TARIK	50000.00	2026-01-21	Mutasi historis sintetis #4970
4971	4	2	2	SETOR	100000.00	2026-01-22	Mutasi historis sintetis #4971
4972	1	1	2	SETOR	150000.00	2026-01-23	Mutasi historis sintetis #4972
4973	2	2	2	SETOR	200000.00	2026-01-24	Mutasi historis sintetis #4973
4974	3	1	2	SETOR	250000.00	2026-01-25	Mutasi historis sintetis #4974
4975	4	2	2	TARIK	300000.00	2026-01-26	Mutasi historis sintetis #4975
4976	1	1	2	SETOR	350000.00	2026-01-27	Mutasi historis sintetis #4976
4977	2	2	2	SETOR	400000.00	2026-01-28	Mutasi historis sintetis #4977
4978	3	1	2	SETOR	450000.00	2026-01-29	Mutasi historis sintetis #4978
4979	4	2	2	SETOR	500000.00	2026-01-30	Mutasi historis sintetis #4979
4980	1	1	2	TARIK	50000.00	2026-01-31	Mutasi historis sintetis #4980
4981	2	2	2	SETOR	100000.00	2026-02-01	Mutasi historis sintetis #4981
4982	3	1	2	SETOR	150000.00	2026-02-02	Mutasi historis sintetis #4982
4983	4	2	2	SETOR	200000.00	2026-02-03	Mutasi historis sintetis #4983
4984	1	1	2	SETOR	250000.00	2026-02-04	Mutasi historis sintetis #4984
4985	2	2	2	TARIK	300000.00	2026-02-05	Mutasi historis sintetis #4985
4986	3	1	2	SETOR	350000.00	2026-02-06	Mutasi historis sintetis #4986
4987	4	2	2	SETOR	400000.00	2026-02-07	Mutasi historis sintetis #4987
4988	1	1	2	SETOR	450000.00	2026-02-08	Mutasi historis sintetis #4988
4989	2	2	2	SETOR	500000.00	2026-02-09	Mutasi historis sintetis #4989
4990	3	1	2	TARIK	50000.00	2026-02-10	Mutasi historis sintetis #4990
4991	4	2	2	SETOR	100000.00	2026-02-11	Mutasi historis sintetis #4991
4992	1	1	2	SETOR	150000.00	2026-02-12	Mutasi historis sintetis #4992
4993	2	2	2	SETOR	200000.00	2026-02-13	Mutasi historis sintetis #4993
4994	3	1	2	SETOR	250000.00	2026-02-14	Mutasi historis sintetis #4994
4995	4	2	2	TARIK	300000.00	2026-02-15	Mutasi historis sintetis #4995
4996	1	1	2	SETOR	350000.00	2026-02-16	Mutasi historis sintetis #4996
4997	2	2	2	SETOR	400000.00	2026-02-17	Mutasi historis sintetis #4997
4998	3	1	2	SETOR	450000.00	2026-02-18	Mutasi historis sintetis #4998
4999	4	2	2	SETOR	500000.00	2026-02-19	Mutasi historis sintetis #4999
5000	1	1	2	TARIK	50000.00	2026-02-20	Mutasi historis sintetis #5000
5001	2	2	2	SETOR	100000.00	2026-02-21	Mutasi historis sintetis #5001
5002	3	1	2	SETOR	150000.00	2026-02-22	Mutasi historis sintetis #5002
5003	4	2	2	SETOR	200000.00	2026-02-23	Mutasi historis sintetis #5003
5004	1	1	2	SETOR	250000.00	2026-02-24	Mutasi historis sintetis #5004
5005	2	2	2	TARIK	300000.00	2026-02-25	Mutasi historis sintetis #5005
5006	3	1	2	SETOR	350000.00	2026-02-26	Mutasi historis sintetis #5006
5007	4	2	2	SETOR	400000.00	2026-02-27	Mutasi historis sintetis #5007
5008	1	1	2	SETOR	450000.00	2026-02-28	Mutasi historis sintetis #5008
5009	2	2	2	SETOR	500000.00	2026-03-01	Mutasi historis sintetis #5009
5010	3	1	2	TARIK	50000.00	2026-03-02	Mutasi historis sintetis #5010
5011	4	2	2	SETOR	100000.00	2026-03-03	Mutasi historis sintetis #5011
5012	1	1	2	SETOR	150000.00	2026-03-04	Mutasi historis sintetis #5012
5013	2	2	2	SETOR	200000.00	2026-03-05	Mutasi historis sintetis #5013
5014	3	1	2	SETOR	250000.00	2026-03-06	Mutasi historis sintetis #5014
5015	4	2	2	TARIK	300000.00	2026-03-07	Mutasi historis sintetis #5015
5016	1	1	2	SETOR	350000.00	2026-03-08	Mutasi historis sintetis #5016
5017	2	2	2	SETOR	400000.00	2026-03-09	Mutasi historis sintetis #5017
5018	3	1	2	SETOR	450000.00	2026-03-10	Mutasi historis sintetis #5018
5019	4	2	2	SETOR	500000.00	2026-03-11	Mutasi historis sintetis #5019
5020	1	1	2	TARIK	50000.00	2026-03-12	Mutasi historis sintetis #5020
5021	2	2	2	SETOR	100000.00	2026-03-13	Mutasi historis sintetis #5021
5022	3	1	2	SETOR	150000.00	2026-03-14	Mutasi historis sintetis #5022
5023	4	2	2	SETOR	200000.00	2026-03-15	Mutasi historis sintetis #5023
5024	1	1	2	SETOR	250000.00	2026-03-16	Mutasi historis sintetis #5024
5025	2	2	2	TARIK	300000.00	2026-03-17	Mutasi historis sintetis #5025
5026	3	1	2	SETOR	350000.00	2026-03-18	Mutasi historis sintetis #5026
5027	4	2	2	SETOR	400000.00	2026-03-19	Mutasi historis sintetis #5027
5028	1	1	2	SETOR	450000.00	2026-03-20	Mutasi historis sintetis #5028
5029	2	2	2	SETOR	500000.00	2026-03-21	Mutasi historis sintetis #5029
5030	3	1	2	TARIK	50000.00	2026-03-22	Mutasi historis sintetis #5030
5031	4	2	2	SETOR	100000.00	2026-03-23	Mutasi historis sintetis #5031
5032	1	1	2	SETOR	150000.00	2026-03-24	Mutasi historis sintetis #5032
5033	2	2	2	SETOR	200000.00	2026-03-25	Mutasi historis sintetis #5033
5034	3	1	2	SETOR	250000.00	2026-03-26	Mutasi historis sintetis #5034
5035	4	2	2	TARIK	300000.00	2026-03-27	Mutasi historis sintetis #5035
5036	1	1	2	SETOR	350000.00	2026-03-28	Mutasi historis sintetis #5036
5037	2	2	2	SETOR	400000.00	2026-03-29	Mutasi historis sintetis #5037
5038	3	1	2	SETOR	450000.00	2026-03-30	Mutasi historis sintetis #5038
5039	4	2	2	SETOR	500000.00	2026-03-31	Mutasi historis sintetis #5039
5040	1	1	2	TARIK	50000.00	2026-04-01	Mutasi historis sintetis #5040
5041	2	2	2	SETOR	100000.00	2026-04-02	Mutasi historis sintetis #5041
5042	3	1	2	SETOR	150000.00	2026-04-03	Mutasi historis sintetis #5042
5043	4	2	2	SETOR	200000.00	2026-04-04	Mutasi historis sintetis #5043
5044	1	1	2	SETOR	250000.00	2026-04-05	Mutasi historis sintetis #5044
5045	2	2	2	TARIK	300000.00	2026-04-06	Mutasi historis sintetis #5045
5046	3	1	2	SETOR	350000.00	2026-04-07	Mutasi historis sintetis #5046
5047	4	2	2	SETOR	400000.00	2026-04-08	Mutasi historis sintetis #5047
5048	1	1	2	SETOR	450000.00	2026-04-09	Mutasi historis sintetis #5048
5049	2	2	2	SETOR	500000.00	2026-04-10	Mutasi historis sintetis #5049
5050	3	1	2	TARIK	50000.00	2026-04-11	Mutasi historis sintetis #5050
5051	4	2	2	SETOR	100000.00	2026-04-12	Mutasi historis sintetis #5051
5052	1	1	2	SETOR	150000.00	2026-04-13	Mutasi historis sintetis #5052
5053	2	2	2	SETOR	200000.00	2026-04-14	Mutasi historis sintetis #5053
5054	3	1	2	SETOR	250000.00	2026-04-15	Mutasi historis sintetis #5054
5055	4	2	2	TARIK	300000.00	2026-04-16	Mutasi historis sintetis #5055
5056	1	1	2	SETOR	350000.00	2026-04-17	Mutasi historis sintetis #5056
5057	2	2	2	SETOR	400000.00	2026-04-18	Mutasi historis sintetis #5057
5058	3	1	2	SETOR	450000.00	2026-04-19	Mutasi historis sintetis #5058
5059	4	2	2	SETOR	500000.00	2026-04-20	Mutasi historis sintetis #5059
5060	1	1	2	TARIK	50000.00	2026-04-21	Mutasi historis sintetis #5060
5061	2	2	2	SETOR	100000.00	2026-04-22	Mutasi historis sintetis #5061
5062	3	1	2	SETOR	150000.00	2026-04-23	Mutasi historis sintetis #5062
5063	4	2	2	SETOR	200000.00	2026-04-24	Mutasi historis sintetis #5063
5064	1	1	2	SETOR	250000.00	2026-04-25	Mutasi historis sintetis #5064
5065	2	2	2	TARIK	300000.00	2026-04-26	Mutasi historis sintetis #5065
5066	3	1	2	SETOR	350000.00	2026-04-27	Mutasi historis sintetis #5066
5067	4	2	2	SETOR	400000.00	2026-04-28	Mutasi historis sintetis #5067
5068	1	1	2	SETOR	450000.00	2026-04-29	Mutasi historis sintetis #5068
5069	2	2	2	SETOR	500000.00	2026-04-30	Mutasi historis sintetis #5069
5070	3	1	2	TARIK	50000.00	2026-05-01	Mutasi historis sintetis #5070
5071	4	2	2	SETOR	100000.00	2026-05-02	Mutasi historis sintetis #5071
5072	1	1	2	SETOR	150000.00	2026-05-03	Mutasi historis sintetis #5072
5073	2	2	2	SETOR	200000.00	2026-05-04	Mutasi historis sintetis #5073
5074	3	1	2	SETOR	250000.00	2026-05-05	Mutasi historis sintetis #5074
5075	4	2	2	TARIK	300000.00	2026-05-06	Mutasi historis sintetis #5075
5076	1	1	2	SETOR	350000.00	2026-05-07	Mutasi historis sintetis #5076
5077	2	2	2	SETOR	400000.00	2026-05-08	Mutasi historis sintetis #5077
5078	3	1	2	SETOR	450000.00	2026-05-09	Mutasi historis sintetis #5078
5079	4	2	2	SETOR	500000.00	2026-05-10	Mutasi historis sintetis #5079
5080	1	1	2	TARIK	50000.00	2026-05-11	Mutasi historis sintetis #5080
5081	2	2	2	SETOR	100000.00	2026-05-12	Mutasi historis sintetis #5081
5082	3	1	2	SETOR	150000.00	2026-05-13	Mutasi historis sintetis #5082
5083	4	2	2	SETOR	200000.00	2026-05-14	Mutasi historis sintetis #5083
5084	1	1	2	SETOR	250000.00	2026-05-15	Mutasi historis sintetis #5084
5085	2	2	2	TARIK	300000.00	2026-05-16	Mutasi historis sintetis #5085
5086	3	1	2	SETOR	350000.00	2026-05-17	Mutasi historis sintetis #5086
5087	4	2	2	SETOR	400000.00	2026-05-18	Mutasi historis sintetis #5087
5088	1	1	2	SETOR	450000.00	2026-05-19	Mutasi historis sintetis #5088
5089	2	2	2	SETOR	500000.00	2026-05-20	Mutasi historis sintetis #5089
5090	3	1	2	TARIK	50000.00	2026-05-21	Mutasi historis sintetis #5090
5091	4	2	2	SETOR	100000.00	2026-05-22	Mutasi historis sintetis #5091
5092	1	1	2	SETOR	150000.00	2026-05-23	Mutasi historis sintetis #5092
5093	2	2	2	SETOR	200000.00	2026-05-24	Mutasi historis sintetis #5093
5094	3	1	2	SETOR	250000.00	2026-05-25	Mutasi historis sintetis #5094
5095	4	2	2	TARIK	300000.00	2026-05-26	Mutasi historis sintetis #5095
5096	1	1	2	SETOR	350000.00	2026-05-27	Mutasi historis sintetis #5096
5097	2	2	2	SETOR	400000.00	2026-05-28	Mutasi historis sintetis #5097
5098	3	1	2	SETOR	450000.00	2026-05-29	Mutasi historis sintetis #5098
5099	4	2	2	SETOR	500000.00	2026-05-30	Mutasi historis sintetis #5099
\.


--
-- Name: audit_log_id_audit_seq; Type: SEQUENCE SET; Schema: sbd; Owner: -
--

SELECT pg_catalog.setval('sbd.audit_log_id_audit_seq', 1, false);


--
-- Name: anggota anggota_nik_key; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.anggota
    ADD CONSTRAINT anggota_nik_key UNIQUE (nik);


--
-- Name: anggota anggota_no_anggota_key; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.anggota
    ADD CONSTRAINT anggota_no_anggota_key UNIQUE (no_anggota);


--
-- Name: anggota anggota_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.anggota
    ADD CONSTRAINT anggota_pkey PRIMARY KEY (id_anggota);


--
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id_audit);


--
-- Name: jadwal_angsuran jadwal_angsuran_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.jadwal_angsuran
    ADD CONSTRAINT jadwal_angsuran_pkey PRIMARY KEY (id_jadwal);


--
-- Name: jenis_simpanan jenis_simpanan_kode_simpanan_key; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.jenis_simpanan
    ADD CONSTRAINT jenis_simpanan_kode_simpanan_key UNIQUE (kode_simpanan);


--
-- Name: jenis_simpanan jenis_simpanan_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.jenis_simpanan
    ADD CONSTRAINT jenis_simpanan_pkey PRIMARY KEY (id_jenis_simpanan);


--
-- Name: kas_akun kas_akun_nama_akun_key; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.kas_akun
    ADD CONSTRAINT kas_akun_nama_akun_key UNIQUE (nama_akun);


--
-- Name: kas_akun kas_akun_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.kas_akun
    ADD CONSTRAINT kas_akun_pkey PRIMARY KEY (id_kas);


--
-- Name: pembayaran_angsuran pembayaran_angsuran_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pembayaran_angsuran
    ADD CONSTRAINT pembayaran_angsuran_pkey PRIMARY KEY (id_pembayaran);


--
-- Name: pengguna pengguna_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pengguna
    ADD CONSTRAINT pengguna_pkey PRIMARY KEY (id_pengguna);


--
-- Name: pengguna pengguna_username_key; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pengguna
    ADD CONSTRAINT pengguna_username_key UNIQUE (username);


--
-- Name: pinjaman pinjaman_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pinjaman
    ADD CONSTRAINT pinjaman_pkey PRIMARY KEY (id_pinjaman);


--
-- Name: rekening_simpanan rekening_simpanan_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.rekening_simpanan
    ADD CONSTRAINT rekening_simpanan_pkey PRIMARY KEY (id_rekening_simpanan);


--
-- Name: transaksi_simpanan transaksi_simpanan_pkey; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.transaksi_simpanan
    ADD CONSTRAINT transaksi_simpanan_pkey PRIMARY KEY (id_transaksi_simpanan);


--
-- Name: jadwal_angsuran uq_jadwal_pinjaman_ke; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.jadwal_angsuran
    ADD CONSTRAINT uq_jadwal_pinjaman_ke UNIQUE (id_pinjaman, angsuran_ke);


--
-- Name: rekening_simpanan uq_rek_anggota_jenis; Type: CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.rekening_simpanan
    ADD CONSTRAINT uq_rek_anggota_jenis UNIQUE (id_anggota, id_jenis_simpanan);


--
-- Name: idx_audit_log_table_time; Type: INDEX; Schema: sbd; Owner: -
--

CREATE INDEX idx_audit_log_table_time ON sbd.audit_log USING btree (table_nama, changed_at DESC);


--
-- Name: idx_jadwal_angsuran_status_tempo; Type: INDEX; Schema: sbd; Owner: -
--

CREATE INDEX idx_jadwal_angsuran_status_tempo ON sbd.jadwal_angsuran USING btree (status_bayar, jatuh_tempo);


--
-- Name: idx_pinjaman_anggota_status; Type: INDEX; Schema: sbd; Owner: -
--

CREATE INDEX idx_pinjaman_anggota_status ON sbd.pinjaman USING btree (id_anggota, status_pinjaman);


--
-- Name: idx_rekening_simpanan_anggota; Type: INDEX; Schema: sbd; Owner: -
--

CREATE INDEX idx_rekening_simpanan_anggota ON sbd.rekening_simpanan USING btree (id_anggota);


--
-- Name: idx_trx_simpanan_tgl_jenis_rek; Type: INDEX; Schema: sbd; Owner: -
--

CREATE INDEX idx_trx_simpanan_tgl_jenis_rek ON sbd.transaksi_simpanan USING btree (jenis_trx, tanggal_trx, id_rekening_simpanan);


--
-- Name: anggota trg_audit_anggota; Type: TRIGGER; Schema: sbd; Owner: -
--

CREATE TRIGGER trg_audit_anggota AFTER INSERT OR DELETE OR UPDATE ON sbd.anggota FOR EACH ROW EXECUTE FUNCTION sbd.fn_audit_log();


--
-- Name: pinjaman trg_audit_pinjaman; Type: TRIGGER; Schema: sbd; Owner: -
--

CREATE TRIGGER trg_audit_pinjaman AFTER INSERT OR DELETE OR UPDATE ON sbd.pinjaman FOR EACH ROW EXECUTE FUNCTION sbd.fn_audit_log();


--
-- Name: jadwal_angsuran jadwal_angsuran_id_pinjaman_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.jadwal_angsuran
    ADD CONSTRAINT jadwal_angsuran_id_pinjaman_fkey FOREIGN KEY (id_pinjaman) REFERENCES sbd.pinjaman(id_pinjaman);


--
-- Name: pembayaran_angsuran pembayaran_angsuran_id_jadwal_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pembayaran_angsuran
    ADD CONSTRAINT pembayaran_angsuran_id_jadwal_fkey FOREIGN KEY (id_jadwal) REFERENCES sbd.jadwal_angsuran(id_jadwal);


--
-- Name: pembayaran_angsuran pembayaran_angsuran_id_kas_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pembayaran_angsuran
    ADD CONSTRAINT pembayaran_angsuran_id_kas_fkey FOREIGN KEY (id_kas) REFERENCES sbd.kas_akun(id_kas);


--
-- Name: pembayaran_angsuran pembayaran_angsuran_id_pengguna_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pembayaran_angsuran
    ADD CONSTRAINT pembayaran_angsuran_id_pengguna_fkey FOREIGN KEY (id_pengguna) REFERENCES sbd.pengguna(id_pengguna);


--
-- Name: pembayaran_angsuran pembayaran_angsuran_id_pinjaman_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pembayaran_angsuran
    ADD CONSTRAINT pembayaran_angsuran_id_pinjaman_fkey FOREIGN KEY (id_pinjaman) REFERENCES sbd.pinjaman(id_pinjaman);


--
-- Name: pinjaman pinjaman_id_anggota_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pinjaman
    ADD CONSTRAINT pinjaman_id_anggota_fkey FOREIGN KEY (id_anggota) REFERENCES sbd.anggota(id_anggota);


--
-- Name: pinjaman pinjaman_id_kas_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pinjaman
    ADD CONSTRAINT pinjaman_id_kas_fkey FOREIGN KEY (id_kas) REFERENCES sbd.kas_akun(id_kas);


--
-- Name: pinjaman pinjaman_id_pengguna_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.pinjaman
    ADD CONSTRAINT pinjaman_id_pengguna_fkey FOREIGN KEY (id_pengguna) REFERENCES sbd.pengguna(id_pengguna);


--
-- Name: rekening_simpanan rekening_simpanan_id_anggota_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.rekening_simpanan
    ADD CONSTRAINT rekening_simpanan_id_anggota_fkey FOREIGN KEY (id_anggota) REFERENCES sbd.anggota(id_anggota);


--
-- Name: rekening_simpanan rekening_simpanan_id_jenis_simpanan_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.rekening_simpanan
    ADD CONSTRAINT rekening_simpanan_id_jenis_simpanan_fkey FOREIGN KEY (id_jenis_simpanan) REFERENCES sbd.jenis_simpanan(id_jenis_simpanan);


--
-- Name: transaksi_simpanan transaksi_simpanan_id_kas_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.transaksi_simpanan
    ADD CONSTRAINT transaksi_simpanan_id_kas_fkey FOREIGN KEY (id_kas) REFERENCES sbd.kas_akun(id_kas);


--
-- Name: transaksi_simpanan transaksi_simpanan_id_pengguna_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.transaksi_simpanan
    ADD CONSTRAINT transaksi_simpanan_id_pengguna_fkey FOREIGN KEY (id_pengguna) REFERENCES sbd.pengguna(id_pengguna);


--
-- Name: transaksi_simpanan transaksi_simpanan_id_rekening_simpanan_fkey; Type: FK CONSTRAINT; Schema: sbd; Owner: -
--

ALTER TABLE ONLY sbd.transaksi_simpanan
    ADD CONSTRAINT transaksi_simpanan_id_rekening_simpanan_fkey FOREIGN KEY (id_rekening_simpanan) REFERENCES sbd.rekening_simpanan(id_rekening_simpanan);


--
-- Name: mv_jadwal_pinjaman; Type: MATERIALIZED VIEW DATA; Schema: sbd; Owner: -
--

REFRESH MATERIALIZED VIEW sbd.mv_jadwal_pinjaman;


--
-- PostgreSQL database dump complete
--

\unrestrict ZVtyfNaTGoAdCD2JEpXuahmsNlqDPKaXYfy1k1iBsXBkw6uXsvLwEiTAZGSkec3

