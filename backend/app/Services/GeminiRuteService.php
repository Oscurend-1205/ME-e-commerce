<?php

namespace App\Services;

use App\Models\PengaturanToko;
use App\Models\Pesanan;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Menghasilkan daftar titik pemberhentian (transit hub) fiksi yang realistis
 * di sepanjang rute pengiriman dari gudang Toko ME ke alamat penerima memakai Google Gemini.
 */
class GeminiRuteService
{
    public function buatRuteUntukPesanan(Pesanan $pesanan): array
    {
        $toko = PengaturanToko::getPengaturan();
        $asal = trim(($toko->nama_toko ?? 'Gudang Toko ME') . ' - ' . ($toko->nama_kota ?: 'Bandung'));
        $tujuan = trim((string) $pesanan->alamat);
        $kurir = $pesanan->kurir?->nama ?? 'Kurir Toko ME';

        $rute = $this->panggilGemini($asal, $tujuan, $kurir);
        if (empty($rute) || count($rute) < 3) {
            $rute = $this->ruteFallback($asal, $tujuan, $kurir);
        }

        // Pastikan titik awal sudah memiliki timestamp saat dikirim.
        $rute[0]['waktu'] = $rute[0]['waktu'] ?? now()->format('d M Y, H:i');

        $pesanan->rute_pemberhentian = $rute;
        $pesanan->indeks_pemberhentian = 0;
        $pesanan->save();

        return $rute;
    }

    private function panggilGemini(string $asal, string $tujuan, string $kurir): array
    {
        $apiKey = (string) config('services.gemini.key');
        if ($apiKey === '') {
            return [];
        }

        $prompt = <<<PROMPT
Buat tepat 5 titik pemberhentian pengiriman paket yang realistis di Indonesia dari:
Asal: {$asal}
Tujuan: {$tujuan}
Kurir: {$kurir}

Aturan:
1. Titik ke-1 adalah gudang asal ({$asal}).
2. Titik ke-2 s/d ke-4 adalah hub/gudang sortir transit yang berada di sepanjang jalur darat/udara yang masuk akal dari asal ke tujuan.
3. Titik ke-5 adalah lokasi tujuan akhir penerima.
4. Koordinat (lat, lng) harus akurat di wilayah Indonesia dan urut dari asal menuju tujuan.
5. Balas HANYA JSON array valid dengan struktur:
[{"nama":"...","kota":"...","lat":-6.9175,"lng":107.6191,"keterangan":"..."}]
PROMPT;

        try {
            $response = Http::timeout(10)->post(
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' . urlencode($apiKey),
                [
                    'contents' => [
                        [
                            'parts' => [['text' => $prompt]],
                        ],
                    ],
                    'generationConfig' => [
                        'responseMimeType' => 'application/json',
                        'temperature' => 0.4,
                    ],
                ]
            );

            if (!$response->successful()) {
                Log::warning('Gemini rute HTTP error: ' . $response->status());
                return [];
            }

            $rawText = data_get($response->json(), 'candidates.0.content.parts.0.text');
            if (!is_string($rawText) || trim($rawText) === '') {
                return [];
            }

            $decoded = json_decode($rawText, true);
            if (!is_array($decoded)) {
                return [];
            }

            return collect($decoded)
                ->filter(fn ($item) => is_array($item) && isset($item['nama'], $item['lat'], $item['lng']))
                ->values()
                ->map(fn (array $item, int $idx) => [
                    'nama' => (string) $item['nama'],
                    'kota' => (string) ($item['kota'] ?? ''),
                    'lat' => (float) $item['lat'],
                    'lng' => (float) $item['lng'],
                    'keterangan' => (string) ($item['keterangan'] ?? 'Paket diproses di lokasi ini.'),
                    'waktu' => $idx === 0 ? now()->format('d M Y, H:i') : null,
                ])
                ->all();
        } catch (\Throwable $e) {
            Log::info('Gemini rute fallback: ' . $e->getMessage());
            return [];
        }
    }

    private function ruteFallback(string $asal, string $tujuan, string $kurir): array
    {
        $tujuanLower = strtolower($tujuan);
        $koordinatKota = [
            'jakarta' => [-6.2088, 106.8456, 'DKI Jakarta'],
            'surabaya' => [-7.2575, 112.7521, 'Surabaya'],
            'malang' => [-7.9666, 112.6326, 'Malang'],
            'semarang' => [-6.9667, 110.4167, 'Semarang'],
            'yogyakarta' => [-7.7956, 110.3695, 'Yogyakarta'],
            'jogja' => [-7.7956, 110.3695, 'Yogyakarta'],
            'medan' => [3.5952, 98.6722, 'Medan'],
            'makassar' => [-5.1477, 119.4327, 'Makassar'],
            'bali' => [-8.6705, 115.2126, 'Denpasar'],
        ];

        $latAkhir = -6.2088;
        $lngAkhir = 106.8456;
        $kotaAkhir = 'Kota Tujuan';
        foreach ($koordinatKota as $kunci => [$lat, $lng, $label]) {
            if (str_contains($tujuanLower, $kunci)) {
                $latAkhir = $lat;
                $lngAkhir = $lng;
                $kotaAkhir = $label;
                break;
            }
        }

        $latAwal = -6.9175;
        $lngAwal = 107.6191;

        return [
            [
                'nama' => 'Gudang Toko ME',
                'kota' => 'Bandung',
                'lat' => $latAwal,
                'lng' => $lngAwal,
                'keterangan' => "Paket diserahkan ke {$kurir} dari {$asal}.",
                'waktu' => now()->format('d M Y, H:i'),
            ],
            [
                'nama' => 'Hub Sortir Utama',
                'kota' => 'Transit Jalur 1',
                'lat' => round($latAwal + ($latAkhir - $latAwal) * 0.35, 5),
                'lng' => round($lngAwal + ($lngAkhir - $lngAwal) * 0.35, 5),
                'keterangan' => 'Paket telah disortir di pusat transit pertama.',
                'waktu' => null,
            ],
            [
                'nama' => "DC {$kotaAkhir}",
                'kota' => $kotaAkhir,
                'lat' => round($latAwal + ($latAkhir - $latAwal) * 0.72, 5),
                'lng' => round($lngAwal + ($lngAkhir - $lngAwal) * 0.72, 5),
                'keterangan' => "Paket tiba di gudang distribusi {$kotaAkhir}.",
                'waktu' => null,
            ],
            [
                'nama' => 'Kurir Mengantar ke Alamat',
                'kota' => $kotaAkhir,
                'lat' => $latAkhir,
                'lng' => $lngAkhir,
                'keterangan' => "Kurir {$kurir} sedang menuju alamat penerima.",
                'waktu' => null,
            ],
        ];
    }
}
