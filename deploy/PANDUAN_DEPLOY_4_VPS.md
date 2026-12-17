# Panduan Deploy 4 VPS — ME E-Commerce (Docker + Nginx Load Balancer)

## Peta Server
| Peran | Hostname | IP Public | Spesifikasi |
|---|---|---|---|
| **Load Balancer** | `server1.me-commerce.id` | `203.194.114.29` | 1 vCPU, 1 GB RAM, 20 GB Disk |
| **App Server 1** | `server2.me-commerce.id` | `202.10.42.88` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |
| **App Server 2** | `server3.me-commerce.id` | `103.247.11.174` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |
| **Database & Cache** | `serverdb.me-commerce.id` | `202.155.13.46` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |

Urutan wajib: **serverdb → server2 → server3 → server1 (LB)**.

---

## Langkah Umum (semua server kecuali LB)

### Install Docker
```bash
apt update && apt upgrade -y
apt install -y ufw git
curl -fsSL https://get.docker.com | sh
```
Jika `get.docker.com` / `download.docker.com` timeout (`curl: (28) SSL connection timeout`), pakai paket Ubuntu:
```bash
apt install -y docker.io docker-compose-v2
systemctl enable --now docker
docker --version && docker compose version
```

### Swap 2 GB
Beberapa VPS sudah punya `/swapfile` 256 MB bawaan provider; ganti dengan 2 GB. `fallocate` kadang gagal, pakai `dd`:
```bash
swapoff -a && rm -f /swapfile
dd if=/dev/zero of=/swapfile bs=1M count=2048 status=progress
chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
free -h   # Swap harus 2.0Gi
```

---

## TAHAP 1 — Database & Redis (`serverdb` / `202.155.13.46`)

1. Jalankan **Langkah Umum** di atas.

2. **Firewall UFW:**
```bash
ufw allow OpenSSH
ufw allow from 202.10.42.88 to any port 3306 proto tcp
ufw allow from 103.247.11.174 to any port 3306 proto tcp
ufw allow from 202.10.42.88 to any port 6379 proto tcp
ufw allow from 103.247.11.174 to any port 6379 proto tcp
ufw --force enable
```

3. **Clone repo & buat password acak** (hex, aman untuk `sed`/`.env`):
```bash
git clone -b fitur/siap-clone-dan-peta https://github.com/Oscurend-1205/ME-e-commerce.git /opt/me-app
cd /opt/me-app/deploy

cat <<EOF > .env
DB_DATABASE=me_ecommerce
DB_USERNAME=me_user
DB_PASSWORD=$(openssl rand -hex 16)
DB_ROOT_PASSWORD=$(openssl rand -hex 16)
REDIS_PASSWORD=$(openssl rand -hex 16)
EOF
chmod 600 .env
cat .env   # catat DB_PASSWORD & REDIS_PASSWORD untuk Tahap 2
```

4. **Jalankan MySQL 8 + Redis 7:**
```bash
docker compose -f docker-compose.db.yml up -d
docker ps
docker logs me_mysql --tail 3   # tunggu "ready for connections"
```

5. **Kunci port Docker (WAJIB).** Docker membuka port lewat iptables sendiri sehingga **UFW tidak berlaku** untuk `3306`/`6379`. Tanpa ini MySQL & Redis terbuka ke internet:
```bash
iptables -I DOCKER-USER -p tcp -m multiport --dports 3306,6379 -j DROP
iptables -I DOCKER-USER -p tcp -s 103.247.11.174 -m multiport --dports 3306,6379 -j ACCEPT
iptables -I DOCKER-USER -p tcp -s 202.10.42.88 -m multiport --dports 3306,6379 -j ACCEPT
iptables -I DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
apt install -y iptables-persistent   # jawab Yes untuk IPv4 & IPv6
netfilter-persistent save
iptables -L DOCKER-USER -n --line-numbers
```
Urutan benar: `ESTABLISHED` → `ACCEPT 202.10.42.88` → `ACCEPT 103.247.11.174` → `DROP`.

6. **Verifikasi:**
```bash
source /opt/me-app/deploy/.env
docker exec me_mysql mysql -u"$DB_USERNAME" -p"$DB_PASSWORD" -e "SHOW DATABASES;"   # ada me_ecommerce
docker exec me_redis redis-cli -a "$REDIS_PASSWORD" ping                             # PONG
```

7. Jika muncul `*** System restart required ***`, jalankan `reboot` (container hidup lagi otomatis).

---

## TAHAP 2 — App Server 1 (`server2` / `202.10.42.88`)

1. Jalankan **Langkah Umum**, lalu firewall:
```bash
ufw allow OpenSSH
ufw allow from 203.194.114.29 to any port 80 proto tcp
ufw --force enable
```

2. **Tes koneksi ke serverdb:**
```bash
timeout 3 bash -c '</dev/tcp/202.155.13.46/3306' && echo "MySQL OK" || echo "MySQL GAGAL"
timeout 3 bash -c '</dev/tcp/202.155.13.46/6379' && echo "Redis OK" || echo "Redis GAGAL"
```

3. **Clone & buat `deploy/app.env`.**
`backend/.env` di-track git (untuk laptop tim) dan berisi key Midtrans sandbox. Server memakai salinannya di `deploy/app.env` (di-ignore git) supaya `git pull` tidak pernah bentrok:
```bash
git clone -b fitur/siap-clone-dan-peta https://github.com/Oscurend-1205/ME-e-commerce.git /opt/me-app
cd /opt/me-app/deploy
cp ../backend/.env app.env
chmod 600 app.env

# set-or-append: ubah baris jika ada, tambahkan jika belum ada
setenv() { grep -q "^$1=" app.env && sed -i "s|^$1=.*|$1=$2|" app.env || echo "$1=$2" >> app.env; }

KEY="base64:$(openssl rand -base64 32)"
echo "APP_KEY: $KEY"   # tidak perlu dicatat; server3 menyalin app.env utuh

setenv APP_KEY "$KEY"
setenv APP_ENV production
setenv APP_DEBUG false
setenv APP_URL http://203.194.114.29
setenv DB_HOST 202.155.13.46
setenv DB_PORT 3306
setenv DB_DATABASE me_ecommerce
setenv DB_USERNAME me_user
setenv DB_PASSWORD <DB_PASSWORD_dari_serverdb>
setenv SESSION_DRIVER redis
setenv CACHE_STORE redis
setenv TRUSTED_PROXIES '*'
setenv REDIS_CLIENT phpredis
setenv REDIS_HOST 202.155.13.46
setenv REDIS_PASSWORD <REDIS_PASSWORD_dari_serverdb>
setenv REDIS_PORT 6379
# setenv MODE_UTS true   # aktifkan jika tombol SIMULASI BAYAR perlu tampil untuk penguji

grep -E "^(APP_KEY|APP_ENV|APP_DEBUG|DB_HOST|SESSION_DRIVER|CACHE_STORE|REDIS_HOST|MIDTRANS_IS_PRODUCTION)=" app.env
```
> `MIDTRANS_IS_PRODUCTION` harus `false` selama key Midtrans masih sandbox (`SB-Mid-...`). APK dibangun dengan default sandbox juga.

4. **Build & jalankan** (build pertama ±5–10 menit):
```bash
docker compose -f docker-compose.app.yml up -d --build
docker ps   # me_app & me_nginx Up
```

5. **Migrasi & seeder (HANYA di server2):**
```bash
docker exec -it me_app php artisan migrate --seed --force
docker exec -it me_app php artisan optimize
```

6. **Tes lokal** (port 80 hanya terbuka untuk LB, jadi tes dari server itu sendiri):
```bash
curl -i http://localhost/api/produk
curl -sI http://localhost/storage/produk/1.jpg | head -1   # 200 = gambar produk tersaji
docker logs me_app --tail 30
```

### Migrasi dari cara lama (`backend/.env` diubah langsung)
Jika server sudah terlanjur memakai `backend/.env` yang diedit:
```bash
cd /opt/me-app
cp backend/.env deploy/app.env
git checkout backend/.env               # kembalikan file yang di-track
grep ^MIDTRANS_ backend/.env            # salin key Midtrans jika di app.env masih kosong:
cd deploy
setenv() { grep -q "^$1=" app.env && sed -i "s|^$1=.*|$1=$2|" app.env || echo "$1=$2" >> app.env; }
setenv MIDTRANS_SERVER_KEY "$(grep ^MIDTRANS_SERVER_KEY= ../backend/.env | cut -d= -f2-)"
setenv MIDTRANS_CLIENT_KEY "$(grep ^MIDTRANS_CLIENT_KEY= ../backend/.env | cut -d= -f2-)"
setenv MIDTRANS_IS_PRODUCTION false
git pull origin fitur/siap-clone-dan-peta
docker compose -f docker-compose.app.yml up -d --build
docker exec -it me_app php artisan optimize
```

---

## TAHAP 3 — App Server 2 (`server3` / `103.247.11.174`)

Sama dengan Tahap 2 langkah 1, 2, 4, 6, **kecuali**:
- `app.env` **disalin utuh dari server2** (APP_KEY wajib identik agar sesi & enkripsi valid di kedua node):
```bash
git clone -b fitur/siap-clone-dan-peta https://github.com/Oscurend-1205/ME-e-commerce.git /opt/me-app
scp root@202.10.42.88:/opt/me-app/deploy/app.env /opt/me-app/deploy/app.env
chmod 600 /opt/me-app/deploy/app.env
```
- **Jangan** jalankan `migrate`. Cukup:
```bash
docker exec -it me_app php artisan optimize
```

---

## TAHAP 3b (Opsional, disarankan) — Storage Bersama via NFS

Tanpa ini, file yang di-upload (gambar produk dari admin, foto profil) hanya ada di server yang menerima request, sehingga gambar kadang 404 tergantung LB mengarah ke mana.

**Di serverdb:**
```bash
apt install -y nfs-kernel-server
mkdir -p /srv/me-storage
mkdir -p /srv/me-storage/produk /srv/me-storage/profil
chown -R 33:33 /srv/me-storage                                    # 33 = www-data di image PHP
cat <<EOF >> /etc/exports
/srv/me-storage 202.10.42.88(rw,sync,no_subtree_check) 103.247.11.174(rw,sync,no_subtree_check)
EOF
exportfs -ra
ufw allow from 202.10.42.88 to any port 2049 proto tcp
ufw allow from 103.247.11.174 to any port 2049 proto tcp
```

**Amankan file lama dulu (di server2 DAN server3)** — volume lama akan dihapus, jadi salin isinya ke serverdb:
```bash
docker run --rm -v deploy_app_storage:/src:ro alpine tar -C /src -cf - . | ssh root@202.155.13.46 "tar -C /srv/me-storage -xf -"
# lalu di serverdb: chown -R 33:33 /srv/me-storage
```
Lakukan dari server2 lalu server3 (file dari keduanya saling melengkapi).

**Di server2 & server3:**
```bash
apt install -y nfs-common
cd /opt/me-app/deploy
docker compose -f docker-compose.app.yml down
docker volume rm deploy_app_storage
docker compose -f docker-compose.app.yml -f docker-compose.storage-nfs.yml up -d
docker exec me_app sh -c 'touch storage/app/public/tes && echo OK'   # harus OK; cek ls di serverdb: /srv/me-storage/tes
```
Setelah ini, setiap perintah `docker compose` di app server harus menyertakan **kedua** file `-f`.

---

## TAHAP 3c (Opsional) — Push Notification Chat via Firebase (FCM)

Tanpa ini chat tetap jalan (polling), tapi notifikasi baru muncul **saat aplikasi terbuka**. Dengan FCM, notifikasi pesan & permintaan teman sampai walau aplikasi ditutup.

1. Buka https://console.firebase.google.com → **Add project** (Analytics boleh dimatikan).
2. **Add app → Android**, package name: `com.fashionstore.fashion_store`. Unduh `google-services.json`, taruh di `mobile/android/app/google-services.json`, lalu build ulang APK. File ini boleh di-commit.
3. Firebase → ⚙ **Project settings → Service accounts → Generate new private key** (file JSON). **File ini rahasia, jangan di-commit dan jangan dikirim ke chat.**
4. Di **server2 & server3**, ubah file JSON itu jadi base64 satu baris lalu masukkan ke `deploy/app.env`:
   ```bash
   cd /opt/me-app/deploy
   echo "FCM_CREDENTIALS_BASE64=$(base64 -w0 /path/ke/service-account.json)" >> app.env
   docker compose -f docker-compose.app.yml -f docker-compose.storage-nfs.yml up -d
   docker exec -it me_app php artisan migrate --force   # hanya di server2: membuat tabel perangkat_fcm
   docker exec -it me_app php artisan optimize
   ```
   Hapus file JSON dari server setelah dipakai.
5. Uji: login di HP, kirim pesan dari akun lain, **tutup aplikasi (swipe dari recent apps)** — notifikasi harus muncul. Log kegagalan ada di `storage/logs/laravel.log` (cari `FCM:`).

---

## TAHAP 4 — Load Balancer (`server1` / `203.194.114.29`)

```bash
apt update && apt install -y nginx ufw
ufw allow OpenSSH
ufw allow 'Nginx Full'
ufw --force enable

cat <<'EOF' > /etc/nginx/sites-available/loadbalancer
upstream me_backend_apps {
    # round-robin (default Nginx)
    server 202.10.42.88:80 max_fails=2 fail_timeout=10s;
    server 103.247.11.174:80 max_fails=2 fail_timeout=10s;
}

server {
    listen 80;
    server_name 203.194.114.29 server1.me-commerce.id;
    client_max_body_size 20M;

    location / {
        proxy_pass http://me_backend_apps;
        proxy_next_upstream error timeout invalid_header http_500 http_502 http_503 http_504;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        add_header X-Upstream-Addr $upstream_addr always;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/loadbalancer /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx
```

### HTTPS (opsional, butuh domain)
Hanya bisa jika DNS `server1.me-commerce.id` (A record) sudah mengarah ke `203.194.114.29`:
```bash
apt install -y certbot python3-certbot-nginx
certbot --nginx -d server1.me-commerce.id
```
Lalu di **server2 & server3**: `setenv APP_URL https://server1.me-commerce.id` di `app.env`, `docker compose ... up -d`, `docker exec me_app php artisan optimize`. APK dibangun ulang dengan `--dart-define=API_URL=https://server1.me-commerce.id/api`.

---

## TAHAP 5 — Pengujian

1. **Distribusi LB:**
```bash
for i in {1..10}; do curl -sI http://203.194.114.29/api/produk | grep -i X-Upstream-Addr; done
```
2. **Failover:** di server2 `docker compose -f /opt/me-app/deploy/docker-compose.app.yml stop` → `http://203.194.114.29/api/produk` tetap 200 (via `103.247.11.174`). Hidupkan lagi dengan `start`.
3. **Stress test:** `apt install -y apache2-utils && ab -n 500 -c 50 http://203.194.114.29/api/produk`

---

## TAHAP 6 — Build APK Android

Build release **otomatis** memakai Load Balancer (`Konstan.apiProduksi` di `mobile/lib/constants.dart`) dan Midtrans **sandbox**:
```bash
cd mobile
flutter build apk --release
# opsional:
#   --dart-define=MODE_UTS=true               tombol SIMULASI BAYAR (backend juga MODE_UTS=true)
#   --dart-define=API_URL=https://.../api     jika server pindah / sudah HTTPS
#   --dart-define=MIDTRANS_PRODUCTION=true    hanya jika backend memakai key Midtrans produksi
```
Hasil: `mobile/build/app/outputs/flutter-apk/app-release.apk`.

### Login Google di APK
Google Sign-In Android hanya berfungsi jika SHA-1 keystore yang menandatangani APK terdaftar:
1. `cd mobile/android && ./gradlew signingReport` → salin SHA-1 varian `release` (tanpa `key.properties` = kunci debug laptop tersebut).
2. Google Cloud Console (project yang sama dengan Web Client ID) → Credentials → **Create OAuth client ID → Android**, package `com.fashionstore.fashion_store`, tempel SHA-1.
3. Agar SHA-1 tetap sama di semua laptop, buat keystore rilis dan isi `mobile/android/key.properties` (lihat komentar di `mobile/android/app/build.gradle.kts`).

---

## Update Kode
```bash
cd /opt/me-app
git pull origin fitur/siap-clone-dan-peta
cd deploy
docker compose -f docker-compose.app.yml up -d --build      # tambah -f docker-compose.storage-nfs.yml jika memakai NFS
docker exec -it me_app php artisan optimize
# migrasi baru: jalankan di SATU server saja
# docker exec -it me_app php artisan migrate --force
```

---

## TAHAP 7 — Catatan Update Aplikasi Terbaru (16 Des 2026)

### Ringkasan Perubahan
- **Portal Operasional Toko & Kurir:** Halaman `/login` (tema cerah), `/portal`, `/toko`, `/toko/produk` (multi-foto baju), dan `/kurir` dengan logo `backend/public/assets/logo.png` serta domain kustom `seller-me-commerce.web.id` di `deploy/nginx-loadbalancer.conf`.
- **Rute Pengiriman Gemini AI & Peta Lacak:** Migrasi `rute_pemberhentian` & `indeks_pemberhentian` pada tabel `pesanan` (`GeminiRuteService`), terhubung ke tombol **Lanjutkan Perjalanan** di `/kurir` dan halaman **Lacak Pengiriman** (`HalamanLacakPengiriman`) di APK.
- **Perbaikan Pembayaran & Ongkir:** Perbaikan `TypeError` sinkronisasi status Midtrans di `MidtransService::getTransactionDetail()` + auto-sync riwayat pesanan, serta kalkulasi ongkir berbasis jarak Haversine & berat di `RajaOngkirService` & `OngkirController`.
- **Upgrade Modul Chat:** Polling cepat (1,2 detik), gelembung adaptif, latar fancy, lampiran foto/dokumen/link, dan bagikan produk katalog (migrasi `pesan_chat`).
- **WebSocket Laravel Reverb (Opsional):** Service ringan `deploy/docker-compose.reverb.yml` (`mem_limit: 128m`, `cpus: "0.25"`) + proxy `/app` di `deploy/nginx-loadbalancer.conf`.
- **APK Release:** `mobile/build/app/outputs/flutter-apk/app-release.apk` (`59.4 MB`), mengarah ke `http://203.194.114.29/api`.

### Langkah Konfigurasi di VPS
1. **Load Balancer (`server1` — `203.194.114.29`):**
   ```bash
   cd /opt/me-app && git pull origin fitur/siap-clone-dan-peta
   cp deploy/nginx-loadbalancer.conf /etc/nginx/sites-available/loadbalancer
   nginx -t && systemctl reload nginx
   ```
2. **App Server 1 (`server2` — `202.10.42.88`):**
   ```bash
   cd /opt/me-app && git pull origin fitur/siap-clone-dan-peta
   grep -q "GEMINI_API_KEY=" deploy/app.env || echo "GEMINI_API_KEY=<ISI_API_KEY_GEMINI_ANDA>" >> deploy/app.env
   docker compose -f deploy/docker-compose.app.yml up -d --build
   docker exec -it me_app php artisan migrate --force
   docker exec -it me_app php artisan optimize:clear
   # Opsional Reverb:
   docker compose -f deploy/docker-compose.reverb.yml up -d --build
   ```
3. **App Server 2 (`server3` — `103.247.11.174`):**
   ```bash
   cd /opt/me-app && git pull origin fitur/siap-clone-dan-peta
   grep -q "GEMINI_API_KEY=" deploy/app.env || echo "GEMINI_API_KEY=<ISI_API_KEY_GEMINI_ANDA>" >> deploy/app.env
   docker compose -f deploy/docker-compose.app.yml up -d --build
   docker exec -it me_app php artisan optimize:clear
   ```
