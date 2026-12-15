C:\Users\ThinkPad>ssh root@202.10.42.88
root@202.10.42.88's password:
Welcome to Ubuntu 24.04 LTS (GNU/Linux 6.8.0-31-generic x86_64)

 * Documentation:  https://help.ubuntu.com
 * Management:     https://landscape.canonical.com
 * Support:        https://ubuntu.com/pro

 System information as of Mon Dec 14 11:50:40 PM WIB 2026

  System load:           0.0
  Usage of /:            6.6% of 39.26GB
  Memory usage:          7%
  Swap usage:            0%
  Processes:             93
  Users logged in:       0
  IPv4 address for eth0: 202.10.42.88
  IPv6 address for eth0: 2001:df0:27b::7fd3:b2cd


Expanded Security Maintenance for Applications is not enabled.

0 updates can be applied immediately.

Enable ESM Apps to receive additional future security updates.
See https://ubuntu.com/esm or run: sudo pro status


The list of available updates is more than a week old.
To check for new updates run: sudo apt update

root@server2:~## Ringkasan Arsitektur & Konfigurasi 4 VPS — ME E-Commerce

Dokumen ini merangkum seluruh spesifikasi, pembagian peran, keputusan teknis, keamanan, dan alur deployment menggunakan **4 VPS** dengan **Docker** dan **Nginx Load Balancer**.

---

## 1. Arsitektur Sistem

```mermaid
flowchart TD
    Client["Aplikasi Flutter (Android / Web / Desktop)"] --> LB["VPS 1: Load Balancer<br/>server1.me-commerce.id (203.194.114.29)<br/>Nginx (least_conn) + UFW"]
    LB -->|Port 80| App1["VPS 2: App Server 1<br/>server2.me-commerce.id (202.10.42.88)<br/>Docker: PHP-FPM 8.3 + Nginx"]
    LB -->|Port 80| App2["VPS 3: App Server 2<br/>server3.me-commerce.id (103.247.11.174)<br/>Docker: PHP-FPM 8.3 + Nginx"]
    App1 -->|Port 3306 & 6379| DB["VPS 4: Database & Cache<br/>serverdb.me-commerce.id (202.155.13.46)<br/>Docker: MySQL 8.0 + Redis 7"]
    App2 -->|Port 3306 & 6379| DB
```

---

## 2. Daftar & Spesifikasi 4 VPS

| Peran | Hostname | IP Public | OS | vCPU / RAM / Disk | Layanan Terpasang |
|---|---|---|---|---|---|
| **Load Balancer** | `server1.me-commerce.id` | `203.194.114.29` | Ubuntu 24.04 LTS | 1 vCPU / 1 GB / 20 GB | Nginx (`least_conn`), UFW |
| **App Server 1** | `server2.me-commerce.id` | `202.10.42.88` | Ubuntu 24.04 LTS | 1 vCPU / 2.3 GB / 40 GB | Docker (PHP 8.3-FPM + Nginx) |
| **App Server 2** | `server3.me-commerce.id` | `103.247.11.174` | Ubuntu 24.04 LTS | 1 vCPU / 2.3 GB / 40 GB | Docker (PHP 8.3-FPM + Nginx) |
| **Database & Cache** | `serverdb.me-commerce.id` | `202.155.13.46` | Ubuntu 24.04 LTS | 1 vCPU / 2.3 GB / 40 GB | Docker (MySQL 8.0 + Redis 7) |

---

## 3. Keputusan Teknis Utama

1. **Komposisi RAM (1 GB untuk LB, 2.3 GB untuk App & DB):**
   - Load Balancer cukup dengan **1 GB RAM** karena Nginx hanya bertindak sebagai *reverse proxy* (~100–200 MB RAM).
   - App Server dan Database menggunakan **> 2 GB RAM** (+ Swap 2 GB di App Server) agar Laravel 11, Filament Admin, OPcache, MySQL 8, dan Redis berjalan stabil tanpa *Out of Memory (OOM)*.
2. **Sistem Operasi Ubuntu 24.04 LTS (Tanpa cPanel):**
   - Pengelolaan dilakukan lewat SSH tanpa cPanel sehingga hemat 1–2 GB RAM dan lebih aman karena hanya port yang dibutuhkan saja yang dibuka.
3. **Algoritma Load Balancer (`least_conn` + Failover):**
   - Menggunakan **`least_conn`** di Nginx agar request diarahkan ke App Server dengan koneksi aktif paling sedikit (lebih adil dibanding *round-robin* saat ada request berat seperti checkout Midtrans atau panel admin).
   - Dilengkapi `max_fails=2 fail_timeout=10s` dan `proxy_next_upstream` agar jika salah satu App Server mati/down, trafik otomatis dialihkan ke server yang masih hidup tanpa *downtime*.
   - Menambahkan header `X-Upstream-Addr` untuk membuktikan pembagian trafik saat demo.
4. **Sinkronisasi Multi-Node via Redis:**
   - `SESSION_DRIVER=redis` dan `CACHE_STORE=redis` diarahkan ke `serverdb` (`202.155.13.46`) agar sesi login pelanggan & admin Filament tetap sinkron meski request berpindah-pindah antara `server2` dan `server3`.
5. **Deployment Berbasis Docker & GitHub:**
   - Menggunakan `backend/Dockerfile` + `deploy/docker-compose.app.yml` + `deploy/docker-compose.db.yml` agar environment `server2` dan `server3` 100% identik.
   - Repo di-clone ke `/opt/me-app` sehingga update kode cukup dengan `git pull` dan `docker compose up -d --build`.
   - Konfigurasi rahasia server disimpan di `deploy/app.env` (di-ignore git, disalin utuh dari server2 ke server3 agar `APP_KEY` identik), bukan di `backend/.env` yang di-track untuk laptop tim — sehingga `git pull` tidak pernah bentrok.
   - Opsional: storage upload dibagi via NFS dari `serverdb` (`docker-compose.storage-nfs.yml`) agar gambar konsisten di kedua App Server.

---

## 4. Keamanan Jaringan (Firewall UFW)

| Server | Port Terbuka | Akses Diizinkan |
|---|---|---|
| **Load Balancer (`203.194.114.29`)** | `22` (SSH), `80` (HTTP), `443` (HTTPS) | Publik |
| **App Server 1 & 2 (`202.10.42.88`, `103.247.11.174`)** | `22` (SSH), `80` (HTTP) | Port `80` **hanya dari IP Load Balancer** (`203.194.114.29`) |
| **Database (`202.155.13.46`)** | `22` (SSH), `3306` (MySQL), `6379` (Redis) | Port `3306` & `6379` **hanya dari IP App Server 1 & 2** |

---

## 5. Ringkasan Pengujian & Update

- **Uji Distribusi Trafik:** `curl -sI http://203.194.114.29/api/produk` (header `X-Upstream-Addr` bergantian antara `202.10.42.88:80` dan `103.247.11.174:80`).
- **Uji Failover:** Matikan container di `server2` (`docker compose stop`) → aplikasi tetap merespons `200 OK` melalui `server3`.
- **Hard Test / Stress Test:** `ab -n 500 -c 50 http://203.194.114.29/api/produk` sambil memantau beban lewat `docker stats` / `htop`.
- **Update Kode dari GitHub (di `server2` & `server3`):**
  ```bash
  cd /opt/me-app
  git pull origin fitur/siap-clone-dan-peta
  docker compose -f deploy/docker-compose.app.yml up -d --build
  ```

---

## 6. File Konfigurasi Terkait
- Panduan langkah demi langkah: [PANDUAN_DEPLOY_4_VPS.md](PANDUAN_DEPLOY_4_VPS.md)
- Dockerfile backend: [Dockerfile](../backend/Dockerfile)
- Compose Database & Redis: [docker-compose.db.yml](docker-compose.db.yml)
- Compose App Server: [docker-compose.app.yml](docker-compose.app.yml)
- Konfigurasi Nginx App & Load Balancer: [nginx-app.conf](nginx-app.conf), [nginx-loadbalancer.conf](nginx-loadbalancer.conf)
