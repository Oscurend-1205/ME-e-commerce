<?php

namespace App\Http\Controllers\Web;

use App\Support\Media;
use App\Http\Controllers\Controller;
use App\Models\FotoProduk;
use App\Models\Kategori;
use App\Models\Produk;
use App\Models\VarianProduk;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class PortalProdukController extends Controller
{
    public function index(Request $request): View
    {
        $cari = $request->string('cari')->trim()->toString();
        $kategoriId = $request->integer('kategori_id');

        $query = Produk::with(['kategori', 'varian', 'fotos'])->latest('id');

        if ($cari !== '') {
            $query->where(function ($q) use ($cari) {
                $q->where('nama', 'like', "%{$cari}%")
                    ->orWhere('merek', 'like', "%{$cari}%")
                    ->orWhere('bahan', 'like', "%{$cari}%");
            });
        }

        if ($kategoriId > 0) {
            $query->where('kategori_id', $kategoriId);
        }

        $produk = $query->paginate(12)->withQueryString();
        $kategoris = Kategori::orderBy('nama')->get();

        return view('portal.toko-produk', compact('produk', 'kategoris', 'cari', 'kategoriId'));
    }

    public function store(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'kategori_id' => ['required', 'integer', 'exists:kategori,id'],
            'nama' => ['required', 'string', 'max:255'],
            'harga' => ['required', 'integer', 'min:1000'],
            'merek' => ['nullable', 'string', 'max:100'],
            'bahan' => ['nullable', 'string', 'max:100'],
            'deskripsi' => ['nullable', 'string', 'max:2000'],
            'gambar' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:4096'],
            'fotos' => ['nullable', 'array', 'max:8'],
            'fotos.*' => ['image', 'mimes:jpg,jpeg,png,webp', 'max:4096'],
            'varian' => ['required', 'array', 'min:1'],
            'varian.*.ukuran' => ['required', 'string', 'max:30'],
            'varian.*.warna' => ['required', 'string', 'max:50'],
            'varian.*.stok' => ['required', 'integer', 'min:0'],
        ], [
            'nama.required' => 'Nama baju wajib diisi.',
            'harga.min' => 'Harga minimal Rp 1.000.',
            'varian.required' => 'Minimal harus ada 1 varian ukuran & warna.',
        ]);

        DB::transaction(function () use ($request, $validated) {
            $daftarFile = [];

            if ($request->hasFile('fotos')) {
                foreach ($request->file('fotos') as $file) {
                    $path = $file->store('produk', Media::disk());
                    $daftarFile[] = basename($path);
                }
            } elseif ($request->hasFile('gambar')) {
                $path = $request->file('gambar')->store('produk', Media::disk());
                $daftarFile[] = basename($path);
            }

            $produk = Produk::create([
                'kategori_id' => $validated['kategori_id'],
                'nama' => trim($validated['nama']),
                'harga' => $validated['harga'],
                'merek' => filled($validated['merek'] ?? null) ? trim($validated['merek']) : 'ME',
                'bahan' => $validated['bahan'] ?? null,
                'deskripsi' => $validated['deskripsi'] ?? null,
                'gambar' => $daftarFile[0] ?? null,
                'tersedia' => true,
            ]);

            foreach ($daftarFile as $urutan => $namaFile) {
                FotoProduk::create([
                    'produk_id' => $produk->id,
                    'nama_file' => $namaFile,
                    'urutan' => $urutan + 1,
                ]);
            }

            foreach ($validated['varian'] as $v) {
                VarianProduk::create([
                    'produk_id' => $produk->id,
                    'ukuran' => trim($v['ukuran']),
                    'warna' => trim($v['warna']),
                    'stok' => (int) $v['stok'],
                ]);
            }
        });

        return back()->with('success', "Baju \"{$validated['nama']}\" berhasil ditambahkan ke katalog Toko ME.");
    }

    public function toggleTersedia(Produk $produk): RedirectResponse
    {
        $produk->tersedia = !$produk->tersedia;
        $produk->save();

        $status = $produk->tersedia ? 'diaktifkan' : 'dinonaktifkan';

        return back()->with('success', "Produk \"{$produk->nama}\" {$status}.");
    }

    public function updateStokVarian(Request $request, VarianProduk $varian): RedirectResponse
    {
        $validated = $request->validate([
            'stok' => ['required', 'integer', 'min:0'],
        ]);

        $varian->stok = (int) $validated['stok'];
        $varian->save();

        return back()->with('success', "Stok varian {$varian->ukuran} / {$varian->warna} diperbarui menjadi {$varian->stok}.");
    }
}
