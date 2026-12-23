@echo off
title ME E-Commerce - Setup Otomatis Setelah Git Clone
color 0B
setlocal

echo ========================================================
echo   ME E-Commerce - Setup Otomatis Proyek (Sekali Jalan)
echo ========================================================
echo.

where php >nul 2>&1 || (echo [GAGAL] PHP tidak ditemukan di PATH. & pause & exit /b 1)
where composer >nul 2>&1 || (echo [GAGAL] Composer tidak ditemukan di PATH. & pause & exit /b 1)
where flutter >nul 2>&1 || (echo [GAGAL] Flutter SDK tidak ditemukan di PATH. & pause & exit /b 1)

cd /d "%~dp0backend"

if not exist ".env" (
    echo [1/6] Menyalin .env.example menjadi .env...
    copy ".env.example" ".env" >nul
) else (
    echo [1/6] File backend\.env sudah tersedia.
)

echo [2/6] Menginstall dependensi PHP ^(composer install^)...
call composer install --no-interaction
if errorlevel 1 (
    echo [GAGAL] composer install gagal.
    pause
    exit /b 1
)

echo.
echo [3/6] Memastikan APP_KEY tersedia...
php -r "if (!preg_match('/^APP_KEY=.+/m', file_get_contents('.env'))) { passthru('php artisan key:generate --ansi', $c); exit($c); }"
if errorlevel 1 (
    echo [GAGAL] Gagal membuat APP_KEY.
    pause
    exit /b 1
)

echo.
echo [4/6] Membuat symlink storage publik...
if not exist "public\storage" (
    php artisan storage:link --no-ansi
)

echo.
echo [5/6] Menyiapkan database dan menjalankan migrasi + seeder...
php database\ensure_db.php >nul 2>&1
if errorlevel 1 (
    echo [INFO] MySQL tidak aktif; beralih otomatis ke SQLite lokal ^(database\database.sqlite^)...
    php -r "$f='.env'; $c=file_get_contents($f); $c=preg_replace('/^DB_CONNECTION=.*/m','DB_CONNECTION=sqlite',$c); file_put_contents($f,$c);"
    if not exist "database\database.sqlite" type nul > "database\database.sqlite"
)

php artisan migrate --seed --force --no-ansi
if errorlevel 1 (
    echo [GAGAL] Migrasi database gagal. Periksa konfigurasi DB di backend\.env.
    pause
    exit /b 1
)

echo.
echo [6/6] Mengunduh dependensi Flutter ^(flutter pub get^)...
cd /d "%~dp0mobile"
call flutter pub get
if errorlevel 1 (
    echo [GAGAL] flutter pub get gagal.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   SETUP SELESAI!
echo   1. Jalankan server   : jalankan_server.bat
echo   2. Jalankan aplikasi : jalankan_aplikasi.bat
echo ========================================================
echo.
pause
