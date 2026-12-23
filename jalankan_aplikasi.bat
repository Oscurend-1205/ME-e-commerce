@echo off
title ME E-Commerce - Flutter App
setlocal

pushd "%~dp0mobile"
if errorlevel 1 (
    echo [GAGAL] Folder mobile tidak ditemukan.
    pause
    exit /b 1
)

if not exist ".dart_tool\package_config.json" (
    echo [INFO] Menyiapkan dependensi Flutter...
    call flutter pub get
    if errorlevel 1 (
        echo [GAGAL] flutter pub get gagal. Pastikan Flutter SDK sudah terpasang dan tersedia di PATH.
        popd
        pause
        exit /b 1
    )
)

echo [INFO] Menjalankan aplikasi ME...
call flutter run %*
set "HASIL=%errorlevel%"
popd
exit /b %HASIL%
