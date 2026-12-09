#!/usr/bin/env bash
set -e

echo "========================================================"
echo "  ME E-Commerce - Setup Otomatis Proyek"
echo "========================================================"

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR/backend"

if [ ! -f ".env" ]; then
  echo "[1/5] Menyalin .env.example menjadi .env..."
  cp .env.example .env
else
  echo "[1/5] File backend/.env sudah tersedia."
fi

echo "[2/5] Menginstall dependensi PHP (composer install)..."
composer install --no-interaction

echo "[3/5] Membuat symlink storage publik..."
if [ ! -e "public/storage" ]; then
  php artisan storage:link --no-ansi || true
fi

echo "[4/5] Menyiapkan database dan menjalankan migrasi + seeder..."
php database/ensure_db.php
php artisan migrate --seed --force --no-ansi

echo "[5/5] Mengunduh dependensi Flutter (flutter pub get)..."
cd "$ROOT_DIR/mobile"
flutter pub get

echo ""
echo "========================================================"
echo "  SETUP SELESAI!"
echo "  1. Jalankan backend: cd backend && php artisan serve --host=0.0.0.0 --port=8000"
echo "  2. Jalankan mobile : cd mobile && flutter run"
echo "========================================================"
