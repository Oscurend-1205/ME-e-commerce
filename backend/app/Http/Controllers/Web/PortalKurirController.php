<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Kurir;
use App\Models\Pesanan;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PortalKurirController extends Controller
{
    public function index(Request $request): View
    {
        $kurirId = $request->integer('kurir_id');
        $tab = $request->string('tab')->toString() ?: 'aktif';
        $cari = $request->string('cari')->trim()->toString();

        $query = Pesanan::with(['kurir', 'detail'])
            ->latest('dikirim_pada')
            ->latest('id');

        if ($tab === 'selesai') {
            $query->where('status', 'selesai');
        } else {
            $query->where('status', 'dikirim');
        }

        if ($kurirId > 0) {
            $query->where('kurir_id', $kurirId);
        }

        if ($cari !== '') {
            $query->where(function ($q) use ($cari) {
                $q->where('nomor_pesanan', 'like', "%{$cari}%")
                    ->orWhere('nomor_resi', 'like', "%{$cari}%")
                    ->orWhere('nama_penerima', 'like', "%{$cari}%")
                    ->orWhere('alamat', 'like', "%{$cari}%");
            });
        }

        $daftarPaket = $query->paginate(12)->withQueryString();
        $kurirs = Kurir::orderBy('nama')->get();

        $jumlahAktif = Pesanan::where('status', 'dikirim')
            ->when($kurirId > 0, fn ($q) => $q->where('kurir_id', $kurirId))
            ->count();

        $jumlahSelesaiHariIni = Pesanan::where('status', 'selesai')
            ->whereDate('selesai_pada', today())
            ->when($kurirId > 0, fn ($q) => $q->where('kurir_id', $kurirId))
            ->count();

        return view('portal.kurir', compact(
            'daftarPaket',
            'kurirs',
            'kurirId',
            'tab',
            'cari',
            'jumlahAktif',
            'jumlahSelesaiHariIni'
        ));
    }

    public function tandaiSelesai(Pesanan $pesanan): RedirectResponse
    {
        if ($pesanan->status !== 'dikirim') {
            return back()->with('error', 'Hanya paket berstatus Dikirim yang dapat diselesaikan kurir.');
        }

        $pesanan->status = 'selesai';
        $pesanan->selesai_pada = now();
        $pesanan->save();

        return back()->with('success', "Paket {$pesanan->nomor_pesanan} telah ditandai selesai diantar.");
    }
}
