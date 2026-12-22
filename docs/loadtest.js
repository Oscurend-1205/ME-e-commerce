// loadtest.js — uji beban 50 user concurrent ke API ME
// Jalankan: k6 run loadtest.js
//
// PENTING soal rate limit:
// Backend membatasi 120 req/menit per IP (tamu) atau per token login (lihat
// RateLimiter::for('api') di backend/app/Providers/AppServiceProvider.php).
// k6 dari 1 IP akan kena 429 setelah ±120 request. Itu perilaku yang BENAR,
// bukan server error. Untuk simulasi 50 user nyata, isi TOKEN di bawah dengan
// token dari beberapa akun uji yang berbeda (masing-masing punya bucket sendiri).

import http from 'k6/http';
import { check } from 'k6';
import { Counter } from 'k6/metrics';

const BASE_URL = __ENV.BASE_URL || 'https://seller-me-commerce.web.id';

// Daftar token opsional, pisahkan dengan koma. Kosongkan untuk tes endpoint publik.
// Ambil token dari POST /api/auth/login. Contoh: 'tokenA,tokenB,tokenC'
const TOKENS = (__ENV.TOKENS || '').split(',').map((t) => t.trim()).filter(Boolean);

const statusCounter = new Counter('status_codes');

export const options = {
  scenarios: {
    users_50: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '30s', target: 50 },
        { duration: '2m', target: 50 },
        { duration: '30s', target: 0 },
      ],
    },
  },
  thresholds: {
    // Longgarkan: endpoint katalog melibatkan query DB + relasi, bukan sekedar file statis
    http_req_duration: ['p(95)<5000'],
    http_req_failed: ['rate<0.10'], // toleransi 429 rate limit sesekali
  },
};

function headers() {
  const h = { 'Accept': 'application/json' };
  if (TOKENS.length > 0) {
    // Setiap VU pakai token berbeda (modulo) supaya terbagi ke bucket rate limit berbeda
    h['Authorization'] = 'Bearer ' + TOKENS[(__VU - 1) % TOKENS.length];
  }
  return h;
}

export default function () {
  const res = http.get(BASE_URL + '/api/produk', { headers: headers() });
  statusCounter.add(1, { status: String(res.status) });
  check(res, {
    'status 200': (r) => r.status === 200,
    'bukan 429': (r) => r.status !== 429,
  });
}
