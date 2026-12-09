@echo off
title ME E-Commerce - Setup Otomatis Setelah Git Clone
color 0B

echo ========================================================
echo   ME E-Commerce - Setup Otomatis Proyek
echo ========================================================
echo.

cd /d "%~dp0backend"

if not exist ".env" (
    echo [1/5] Menyalin .env.example menjadi .env...
    copy ".env.example" ".env" >nul
) else (
    echo [1/5] File backend\.env sudah tersedia.
)

echo [2/5] Menginstall dependensi PHP (composer install)...
call composer install --no-interaction
if errorlevel 1 (
    echo [GAGAL] composer install gagal. Pastikan PHP dan Composer terpasang.
    pause
    exit /b 1
)

echo.
echo [3/5] Membuat symlink storage publik...
if not exist "public\storage" (
    php artisan storage:link --no-ansi
)

echo.
echo [4/5] Menyiapkan database dan menjalankan migrasi + seeder...
php database\ensure_db.php
if errorlevel 1 (
    echo [GAGAL] Tidak bisa terhubung ke MySQL. Pastikan Laragon / XAMPP MySQL sudah aktif!
    pause
    exit /b 1
)

php artisan migrate --seed --force --no-ansi
if errorlevel 1 (
    echo [GAGAL] Migrasi database gagal. Periksa konfigurasi DB di backend\.env.
    pause
    exit /b 1
)

echo.
echo [5/5] Mengunduh dependensi Flutter (flutter pub get)...
cd /d "%~dp0mobile"
call flutter pub get
if errorlevel 1 (
    echo [GAGAL] flutter pub get gagal. Pastikan Flutter SDK sudah terpasang.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   SETUP SELESAI!
echo   1. Jalankan server: klik dua kali jalankan_server.bat
echo   2. Jalankan aplikasi: cd mobile ^&^& flutter run
echo ========================================================
echo.
pause
