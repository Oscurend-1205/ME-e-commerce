<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Kurir;
use App\Models\Pesanan;
use App\Services\GeminiRuteService;
use App\Support\StatusPesanan;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PortalTokoController extends Controller
{
    public function index(Request $request): View
    {
        $filterStatus = $request->string('status')->toString();
        $cari = $request->string('cari')->trim()->toString();

        $query = Pesanan::with(['pelanggan', 'kurir', 'detail.varian.produk'])
            ->latest('id');

        if ($filterStatus !== '' && array_key_exists($filterStatus, StatusPesanan::LABEL)) {
            $query->where('status', $filterStatus);
        } elseif ($filterStatus === 'perlu_aksi') {
            $query->whereIn('status', StatusPesanan::PERLU_TINDAKAN);
        }

        if ($cari !== '') {
            $query->where(function ($q) use ($cari) {
                $q->where('nomor_pesanan', 'like', "%{$cari}%")
                    ->orWhere('nama_penerima', 'like', "%{$cari}%")
                    ->orWhere('nomor_resi', 'like', "%{$cari}%");
            });
        }

        $pesanan = $query->paginate(12)->withQueryString();

        $ringkasan = [
            'perlu_aksi' => Pesanan::whereIn('status', StatusPesanan::PERLU_TINDAKAN)->count(),
            'diproses' => Pesanan::where('status', 'diproses')->count(),
            'dikirim' => Pesanan::where('status', 'dikirim')->count(),
            'selesai_hari_ini' => Pesanan::where('status', 'selesai')
                ->whereDate('selesai_pada', today())
                ->count(),
        ];

        $kurirs = Kurir::orderBy('nama')->get();

        return view('portal.toko', compact('pesanan', 'ringkasan', 'kurirs', 'filterStatus', 'cari'));
    }

    public function updateStatus(Request $request, Pesanan $pesanan): RedirectResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'string'],
            'kurir_id' => ['nullable', 'integer', 'exists:kurir,id'],
            'nomor_resi' => ['nullable', 'string', 'max:100'],
        ]);

        $statusBaru = $validated['status'];
        $transisiSah = Pesanan::TRANSISI_SAH[$pesanan->status] ?? [];

        if (!in_array($statusBaru, $transisiSah, true)) {
            return back()->with('error', "Perubahan status dari {$pesanan->status} ke {$statusBaru} tidak diizinkan.");
        }

        if ($statusBaru === 'dikirim') {
            $request->validate([
                'nomor_resi' => ['required', 'string', 'max:100'],
            ], [
                'nomor_resi.required' => 'Nomor resi wajib diisi sebelum mengirim pesanan.',
            ]);

            if (!empty($validated['kurir_id'])) {
                $pesanan->kurir_id = $validated['kurir_id'];
            }
            $pesanan->nomor_resi = trim((string) $validated['nomor_resi']);
            $pesanan->dikirim_pada = now();
        }

        if ($statusBaru === 'selesai') {
            $pesanan->selesai_pada = now();
        }

        $pesanan->status = $statusBaru;
        $pesanan->save();

        if ($statusBaru === 'dikirim') {
            app(GeminiRuteService::class)->buatRuteUntukPesanan($pesanan);
        }

        return back()->with('success', "Pesanan {$pesanan->nomor_pesanan} diperbarui ke status " . StatusPesanan::label($statusBaru) . '.');
    }
}
