@echo off
title ME E-Commerce - Database Check & Server Launcher
color 0A

echo ========================================================
echo   ME E-Commerce - Pemeriksaan Database ^& Server
echo ========================================================
echo.

REM 1. Jalankan ADB Reverse secara otomatis jika adb tersedia
set ADB_PATH=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
if exist "%ADB_PATH%" (
    echo [1/4] Menghubungkan ADB Reverse ke HP...
    "%ADB_PATH%" reverse tcp:8000 tcp:8000 >nul 2>&1
    if %errorlevel% equ 0 (
        echo      ^> Sukses! Port 8000 berhasil di-reverse ke HP.
    ) else (
        echo      ^> Info: HP belum terhubung via USB, atau USB debugging nonaktif.
    )
) else (
    echo [1/4] ADB tidak ditemukan di %ADB_PATH%.
)

echo.
echo [2/4] Memeriksa dependensi backend dan symlink storage...
cd /d "%~dp0backend"

if not exist ".env" (
    copy ".env.example" ".env" >nul
)

if not exist "vendor\autoload.php" (
    echo      ^> Folder vendor belum ada, menjalankan composer install...
    call composer install --no-interaction
    if errorlevel 1 goto database_error
)

if not exist "public\storage" (
    php artisan storage:link --no-ansi >nul 2>&1
)

echo.
echo [3/4] Memeriksa koneksi database dan migrasi Laravel...
php artisan config:clear --no-ansi
if errorlevel 1 goto database_error

php artisan db:show --no-ansi >nul 2>&1
if errorlevel 1 (
    echo      ^> Database belum siap, mencoba membuat database dan menjalankan seeder...
    php database\ensure_db.php
    if errorlevel 1 goto database_error
    php artisan migrate --seed --force --no-ansi
    if errorlevel 1 goto database_error
) else (
    php artisan migrate --force --no-ansi
    if errorlevel 1 goto database_error
)

echo.
echo [4/4] Database terhubung. Menjalankan server di Port 8000...
echo ========================================================
echo   Server berjalan di Port 8000.
echo      - URL Lokal Laptop : http://127.0.0.1:8000
echo      - URL HP (USB ADB) : http://127.0.0.1:8000/api
echo      - URL HP (Wi-Fi)   : http://192.168.1.9:8000/api
echo.
echo ========================================================
echo   Server sedang berjalan. Tekan Ctrl+C untuk berhenti.
echo ========================================================
echo.

php artisan serve --host=0.0.0.0 --port=8000
exit /b %errorlevel%

:database_error
echo.
echo ========================================================
echo   Koneksi database / setup backend gagal. Server tidak dijalankan.
echo.
echo   Untuk MySQL/Laragon:
echo   1. Buka Laragon dan klik Start All.
echo   2. Pastikan MySQL aktif pada host dan port di backend\.env.
echo   3. Pastikan Composer dan PHP sudah terpasang di PATH.
echo   4. Jalankan setup_proyek.bat jika baru pertama kali clone.
echo ========================================================
echo.
pause
exit /b 1
