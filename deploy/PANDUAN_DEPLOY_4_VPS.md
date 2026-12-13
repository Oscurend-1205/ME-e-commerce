# Panduan Deploy 4 VPS — ME E-Commerce (Docker + Nginx Load Balancer)

## Peta Server
| Peran | Hostname | IP Public | Spesifikasi |
|---|---|---|---|
| **Load Balancer** | `server1.me-commerce.id` | `203.194.114.29` | 1 vCPU, 1 GB RAM, 20 GB Disk |
| **App Server 1** | `server2.me-commerce.id` | `202.10.42.88` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |
| **App Server 2** | `server3.me-commerce.id` | `103.247.11.174` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |
| **Database & Cache** | `serverdb.me-commerce.id` | `202.155.13.46` | 1 vCPU, 2.3 GB RAM, 40 GB Disk |

---

## TAHAP 1 — Setup Database & Redis (`serverdb` / `202.155.13.46`)

```bash
ssh root@202.155.13.46
```

1. **Install Docker & Firewall:**
```bash
apt update && apt upgrade -y
curl -fsSL https://get.docker.com | sh
apt install -y ufw git
```

2. **Kunci Firewall UFW (Hanya izinkan App Server 1 & 2):**
```bash
ufw allow OpenSSH
ufw allow from 202.10.42.88 to any port 3306 proto tcp
ufw allow from 103.247.11.174 to any port 3306 proto tcp
ufw allow from 202.10.42.88 to any port 6379 proto tcp
ufw allow from 103.247.11.174 to any port 6379 proto tcp
ufw --force enable
```

3. **Clone repo & jalankan MySQL 8 + Redis:**
```bash
git clone -b fitur/siap-clone-dan-peta https://github.com/Oscurend-1205/ME-e-commerce.git /opt/me-app
cd /opt/me-app/deploy

# Ganti password di bawah dengan password kuat pilihan Anda (catat untuk Tahap 2!)
cat <<EOF > .env
DB_DATABASE=me_ecommerce
DB_USERNAME=me_user
DB_PASSWORD=GantiPasswordDbKuat123!
DB_ROOT_PASSWORD=GantiRootDbKuat123!
REDIS_PASSWORD=GantiPasswordRedisKuat123!
EOF

docker compose -f docker-compose.db.yml up -d
docker ps
```

---

## TAHAP 2 — Setup App Server 1 (`202.10.42.88`) & App Server 2 (`103.247.11.174`)

Ulangi langkah yang sama di **kedua** server (`server2` dan `server3`):

```bash
ssh root@202.10.42.88
# (lalu ulangi di: ssh root@103.247.11.174)
```

1. **Install Docker + Swap 2 GB + Firewall:**
```bash
apt update && apt upgrade -y
curl -fsSL https://get.docker.com | sh
apt install -y ufw git

# Tambah Swap 2 GB agar build Docker aman
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# Izinkan port 80 hanya dari Load Balancer (203.194.114.29)
ufw allow OpenSSH
ufw allow from 203.194.114.29 to any port 80 proto tcp
ufw --force enable
```

2. **Clone repo & arahkan `.env` ke Database Server (`202.155.13.46`):**
```bash
git clone -b fitur/siap-clone-dan-peta https://github.com/Oscurend-1205/ME-e-commerce.git /opt/me-app
cd /opt/me-app/backend

# Sesuaikan nilai berikut di backend/.env
sed -i 's|^APP_URL=.*|APP_URL=http://203.194.114.29|' .env
sed -i 's|^DB_HOST=.*|DB_HOST=202.155.13.46|' .env
sed -i 's|^DB_USERNAME=.*|DB_USERNAME=me_user|' .env
sed -i 's|^DB_PASSWORD=.*|DB_PASSWORD=GantiPasswordDbKuat123!|' .env
sed -i 's|^SESSION_DRIVER=.*|SESSION_DRIVER=redis|' .env
sed -i 's|^CACHE_STORE=.*|CACHE_STORE=redis|' .env
sed -i 's|^TRUSTED_PROXIES=.*|TRUSTED_PROXIES=*|' .env

cat <<EOF >> .env
REDIS_HOST=202.155.13.46
REDIS_PASSWORD=GantiPasswordRedisKuat123!
REDIS_PORT=6379
EOF
```

3. **Build & Jalankan Container:**
```bash
cd /opt/me-app/deploy
docker compose -f docker-compose.app.yml up -d --build
docker ps
```

4. **Jalankan Migrasi & Seeder (CUKUP DI `server2` SAJA, JANGAN di `server3`):**
```bash
docker exec -it me_app php artisan migrate --seed --force
docker exec -it me_app php artisan optimize
```
*(Di `server3`, cukup jalankan `docker exec -it me_app php artisan optimize`.)*

---

## TAHAP 3 — Aktifkan Load Balancer (`server1` / `203.194.114.29`)

```bash
ssh root@203.194.114.29
```

Salin konfigurasi dari `deploy/nginx-loadbalancer.conf` (atau tempel langsung):
```bash
cat <<'EOF' > /etc/nginx/sites-available/loadbalancer
upstream me_backend_apps {
    least_conn;
    server 202.10.42.88:80 max_fails=2 fail_timeout=10s;
    server 103.247.11.174:80 max_fails=2 fail_timeout=10s;
}

server {
    listen 80;
    server_name 203.194.114.29;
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

---

## TAHAP 4 — Pengujian (Demo Tugas & Hard Test)

1. **Uji Distribusi Load Balancer:**
```bash
for i in {1..10}; do curl -sI http://203.194.114.29/api/produk | grep -i X-Upstream-Addr; done
```
Harus terlihat trafik terbagi antara `202.10.42.88:80` dan `103.247.11.174:80`!

2. **Uji Failover (Simulasi Server Mati):**
- Di `server2`, jalankan: `docker compose -f /opt/me-app/deploy/docker-compose.app.yml stop`
- Akses `http://203.194.114.29/api/produk` — **tetap 200 OK** dilayani oleh `103.247.11.174:80`!
- Hidupkan kembali: `docker compose -f /opt/me-app/deploy/docker-compose.app.yml start`

3. **Hard Test / Stress Test (di `server1` atau laptop):**
```bash
apt install -y apache2-utils
ab -n 500 -c 50 http://203.194.114.29/api/produk
```

4. **Sambungkan Flutter ke Load Balancer:**
```bash
cd mobile
flutter run --dart-define=API_URL=http://203.194.114.29/api
```
