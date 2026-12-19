-- backup database (jalankan di git bash / terminal (cmd) yang memiliki pg_dump.exe)
-- Versi Git Bash
"lokasi/path menyimpan pg_dump.exe" \
    -h localhost \
    -p 5432 \
    -U postgres \
    -Fp \
    --no-owner \
    --no-privileges \
    -f ./backup/sbd_koperasi_db.sql \
    sistem_koperasi

-- Versi terminal (cmd)
"lokasi/path menyimpan pg_dump.exe" ^
    -h localhost ^
    -p 5432 ^
    -U postgres ^
    -Fp ^
    --no-owner ^
    --no-privileges ^
    -f ./backup/sbd_koperasi_db.sql ^
    sistem_koperasi

-- restore database dengan menggunakan psql (jalankan di termminal)
-- 1. buat db baru yang akan jadi tempat melakukan restore
-- Versi Git Bash
"lokasi/path yang menyimpan psql.exe" -h localhost -p 5432 -U postgres -d postgres \
  -c "CREATE DATABASE sbd_koperasi_restore;"

-- Versi Terminal
"lokasi/path yang menyimpan psql.exe" -h localhost -p 5432 -U postgres -d postgres ^
  -c "CREATE DATABASE sbd_koperasi_restore;"

-- 2. eksekusi file .sql ke database baru (berhenti otomatis jika ada error)
-- Versi Git Bash
"lokasi/path yang menyimpan psql.exe" -h localhost -p 5432 -U postgres -d sbd_koperasi_restore \
  -v ON_ERROR_STOP=1 \
  -f ./restore/sbd_koperasi_db.sql

-- Versi Terminal
"lokasi/path yang menyimpan psql.exe" -h localhost -p 5432 -U postgres -d sbd_koperasi_restore ^
  -v ON_ERROR_STOP=1 ^
  -f ./backup/sbd_koperasi_db.sql