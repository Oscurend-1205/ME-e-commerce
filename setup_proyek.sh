#!/usr/bin/env bash
set -e

echo "========================================================"
echo "  ME E-Commerce - Setup Otomatis Proyek (Sekali Jalan)"
echo "========================================================"

for cmd in php composer flutter; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[GAGAL] '$cmd' tidak ditemukan di PATH."
    exit 1
  fi
done

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR/backend"

if [ ! -f ".env" ]; then
  echo "[1/6] Menyalin .env.example menjadi .env..."
  cp .env.example .env
else
  echo "[1/6] File backend/.env sudah tersedia."
fi

echo "[2/6] Menginstall dependensi PHP (composer install)..."
composer install --no-interaction

echo "[3/6] Memastikan APP_KEY tersedia..."
php -r "if (!preg_match('/^APP_KEY=.+/m', file_get_contents('.env'))) { passthru('php artisan key:generate --ansi', \$c); exit(\$c); }"

echo "[4/6] Membuat symlink storage publik..."
if [ ! -e "public/storage" ]; then
  php artisan storage:link --no-ansi || true
fi

echo "[5/6] Menyiapkan database dan menjalankan migrasi + seeder..."
if ! php database/ensure_db.php >/dev/null 2>&1; then
  echo "[INFO] MySQL tidak aktif; beralih otomatis ke SQLite lokal (database/database.sqlite)..."
  php -r "\$f='.env'; \$c=file_get_contents(\$f); \$c=preg_replace('/^DB_CONNECTION=.*/m','DB_CONNECTION=sqlite',\$c); file_put_contents(\$f,\$c);"
  touch database/database.sqlite
fi
php artisan migrate --seed --force --no-ansi

echo "[6/6] Mengunduh dependensi Flutter (flutter pub get)..."
cd "$ROOT_DIR/mobile"
flutter pub get

echo ""
echo "========================================================"
echo "  SETUP SELESAI!"
echo "  1. Jalankan backend: cd backend && php artisan serve --host=0.0.0.0 --port=8000"
echo "  2. Jalankan mobile : cd mobile && flutter run"
echo "========================================================"
