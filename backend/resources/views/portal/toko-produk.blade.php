@extends('portal.layout')

@section('title', 'Katalog & Input Baju — Toko ME')

@section('content')
<div class="space-y-6">
    {{-- Sub-navigasi Portal Toko --}}
    <div class="flex items-center gap-2 border-b border-[#E7E2DA] pb-3 text-sm">
        <a href="{{ route('portal.toko') }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium bg-white text-stone-600 border border-[#E7E2DA] hover:bg-stone-50 transition">
            <i data-lucide="clipboard-list" class="w-4 h-4"></i>
            <span>Pesanan Masuk</span>
        </a>
        <a href="{{ route('portal.toko.produk') }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium bg-stone-900 text-white">
            <i data-lucide="shirt" class="w-4 h-4 text-amber-400"></i>
            <span>Katalog &amp; Input Baju</span>
        </a>
    </div>

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-stone-900 tracking-tight flex items-center gap-2.5">
                <i data-lucide="shirt" class="w-6 h-6 text-amber-600 anim-box"></i>
                <span>Katalog &amp; Input Baju ME</span>
            </h1>
            <p class="text-sm text-stone-600 mt-0.5">Tambahkan koleksi baju baru lengkap dengan varian ukuran, warna, dan stok.</p>
        </div>

        <form method="GET" action="{{ route('portal.toko.produk') }}" class="flex flex-wrap items-center gap-2">
            <select name="kategori_id" onchange="this.form.submit()"
                    class="px-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500">
                <option value="0">Semua Kategori</option>
                @foreach($kategoris as $kat)
                    <option value="{{ $kat->id }}" @selected($kategoriId === $kat->id)>{{ $kat->nama }}</option>
                @endforeach
            </select>
            <input type="text" name="cari" value="{{ $cari }}" placeholder="Cari nama baju / bahan..."
                   class="px-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500 w-48 sm:w-56">
            <button type="submit" class="px-3.5 py-2 bg-stone-900 text-white rounded-xl text-sm font-medium hover:bg-stone-800 transition">
                Cari
            </button>
        </form>
    </div>

    {{-- Form Input Baju Baru --}}
    <div class="bg-white border border-[#E7E2DA] rounded-2xl p-5 sm:p-6 shadow-xs">
        <div class="flex items-center justify-between mb-4 pb-3 border-b border-stone-100">
            <h2 class="font-semibold text-stone-900 flex items-center gap-2">
                <i data-lucide="plus-circle" class="w-5 h-5 text-amber-600"></i>
                <span>Input Baju Baru</span>
            </h2>
            <span class="text-xs text-stone-500">Langsung tampil di aplikasi &amp; katalog</span>
        </div>

        <form method="POST" action="{{ route('portal.toko.produk.store') }}" enctype="multipart/form-data" class="space-y-5">
            @csrf

            <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <div class="sm:col-span-2">
                    <label class="block text-xs font-medium text-stone-700 mb-1">Nama Baju *</label>
                    <input type="text" name="nama" value="{{ old('nama') }}" required placeholder="Contoh: Kemeja Linen Oversize ME"
                           class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">
                </div>

                <div>
                    <label class="block text-xs font-medium text-stone-700 mb-1">Kategori *</label>
                    <select name="kategori_id" required
                            class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">
                        @foreach($kategoris as $kat)
                            <option value="{{ $kat->id }}" @selected(old('kategori_id') == $kat->id)>{{ $kat->nama }}</option>
                        @endforeach
                    </select>
                </div>

                <div>
                    <label class="block text-xs font-medium text-stone-700 mb-1">Harga (Rp) *</label>
                    <input type="number" name="harga" value="{{ old('harga', 125000) }}" min="1000" step="500" required
                           class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">
                </div>

                <div>
                    <label class="block text-xs font-medium text-stone-700 mb-1">Merek</label>
                    <input type="text" name="merek" value="{{ old('merek', 'ME') }}" placeholder="ME"
                           class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">
                </div>

                <div>
                    <label class="block text-xs font-medium text-stone-700 mb-1">Bahan</label>
                    <input type="text" name="bahan" value="{{ old('bahan') }}" placeholder="Katun Combed 24s / Linen"
                           class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">
                </div>

                <div class="sm:col-span-2">
                    <label class="block text-xs font-medium text-stone-700 mb-1">Foto Baju (Bisa pilih lebih dari 1, maks 8 foto)</label>
                    <input id="input-fotos" type="file" name="fotos[]" multiple accept="image/*"
                           onchange="tambahFotoBaju(this)"
                           class="w-full px-3 py-1.5 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-xs text-stone-600 file:mr-3 file:py-1 file:px-3 file:rounded-lg file:border-0 file:bg-amber-100 file:text-amber-800 file:font-medium">
                    <div id="preview-fotos" class="flex flex-wrap gap-2 mt-2.5 items-center">
                        <button type="button" onclick="document.getElementById('input-fotos').click()"
                                title="Tambah foto baju"
                                class="w-14 h-14 aspect-square rounded-xl border-2 border-dashed border-amber-400 bg-amber-50/60 hover:bg-amber-100/70 text-amber-700 flex items-center justify-center transition shrink-0">
                            <i data-lucide="plus" class="w-5 h-5"></i>
                        </button>
                    </div>
                </div>

                <div class="sm:col-span-2 lg:col-span-4">
                    <label class="block text-xs font-medium text-stone-700 mb-1">Deskripsi Singkat</label>
                    <textarea name="deskripsi" rows="2" placeholder="Jelaskan potongan, kenyamanan bahan, atau panduan ukuran..."
                              class="w-full px-3.5 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm focus:bg-white focus:outline-none focus:border-amber-500">{{ old('deskripsi') }}</textarea>
                </div>
            </div>

            {{-- Varian Ukuran & Warna --}}
            <div class="pt-3 border-t border-stone-100">
                <div class="flex items-center justify-between mb-2.5">
                    <span class="text-xs font-semibold text-stone-700 uppercase tracking-wider">Varian Ukuran, Warna &amp; Stok *</span>
                    <button type="button" onclick="tambahBarisVarian()"
                            class="inline-flex items-center gap-1 text-xs font-medium text-amber-700 hover:text-amber-800 bg-amber-50 border border-amber-200 px-2.5 py-1 rounded-lg transition">
                        <i data-lucide="plus" class="w-3.5 h-3.5"></i>
                        <span>Tambah Varian</span>
                    </button>
                </div>

                <div id="daftar-varian" class="space-y-2">
                    <div class="grid grid-cols-12 gap-2 items-center varian-row">
                        <div class="col-span-4 sm:col-span-3">
                            <input type="text" name="varian[0][ukuran]" value="M" required placeholder="Ukuran (S/M/L/XL)"
                                   class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                        </div>
                        <div class="col-span-4 sm:col-span-5">
                            <input type="text" name="varian[0][warna]" value="Hitam" required placeholder="Warna (Hitam/Putih/Cream)"
                                   class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                        </div>
                        <div class="col-span-3">
                            <input type="number" name="varian[0][stok]" value="10" min="0" required placeholder="Stok"
                                   class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                        </div>
                        <div class="col-span-1 text-right">
                            <button type="button" onclick="hapusBarisVarian(this)" title="Hapus varian"
                                    class="p-2 text-stone-400 hover:text-red-600 transition">
                                <i data-lucide="trash-2" class="w-4 h-4"></i>
                            </button>
                        </div>
                    </div>
                </div>
            </div>

            <div class="flex justify-end pt-2">
                <button type="submit"
                        class="inline-flex items-center gap-2 px-5 py-2.5 bg-amber-600 hover:bg-amber-700 text-white font-semibold rounded-xl text-sm transition shadow-xs">
                    <i data-lucide="save" class="w-4 h-4"></i>
                    <span>Simpan Baju ke Katalog</span>
                </button>
            </div>
        </form>
    </div>

    {{-- Daftar Katalog Baju --}}
    <div class="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
        @forelse($produk as $item)
            <div class="bg-white border border-[#E7E2DA] rounded-2xl p-4 flex flex-col justify-between gap-4 shadow-xs">
                <div class="space-y-3">
                    <div class="flex items-start gap-3">
                        @php
                            $fotoList = $item->fotos->isNotEmpty()
                                ? $item->fotos->pluck('url')->values()->all()
                                : [$item->gambar_url];
                        @endphp
                        <div class="relative w-20 h-20 rounded-xl overflow-hidden bg-stone-100 border border-[#E7E2DA] shrink-0 group"
                             data-slider='@json($fotoList)' data-index="0">
                            <img src="{{ $fotoList[0] }}" alt="{{ $item->nama }}"
                                 class="w-full h-full object-cover slider-img transition duration-200">
                            @if(count($fotoList) > 1)
                                <button type="button" onclick="geserFoto(this, -1)"
                                        class="absolute left-0.5 top-1/2 -translate-y-1/2 w-5 h-5 rounded-full bg-white/85 text-stone-800 flex items-center justify-center opacity-0 group-hover:opacity-100 transition shadow-xs">
                                    <i data-lucide="chevron-left" class="w-3.5 h-3.5"></i>
                                </button>
                                <button type="button" onclick="geserFoto(this, 1)"
                                        class="absolute right-0.5 top-1/2 -translate-y-1/2 w-5 h-5 rounded-full bg-white/85 text-stone-800 flex items-center justify-center opacity-0 group-hover:opacity-100 transition shadow-xs">
                                    <i data-lucide="chevron-right" class="w-3.5 h-3.5"></i>
                                </button>
                                <span class="slider-badge absolute bottom-1 right-1 text-[10px] font-medium bg-stone-900/75 text-white px-1.5 py-0.5 rounded">
                                    1/{{ count($fotoList) }}
                                </span>
                            @endif
                        </div>
                        <div class="min-w-0 flex-1">
                            <div class="flex items-center justify-between gap-2">
                                <span class="text-[11px] font-medium text-amber-800 bg-amber-50 px-2 py-0.5 rounded-full">
                                    {{ $item->kategori?->nama ?? 'Umum' }}
                                </span>
                                <span class="text-[11px] font-medium px-2 py-0.5 rounded-full {{ $item->tersedia ? 'bg-emerald-50 text-emerald-700' : 'bg-stone-100 text-stone-500' }}">
                                    {{ $item->tersedia ? 'Aktif' : 'Nonaktif' }}
                                </span>
                            </div>
                            <h3 class="font-semibold text-stone-900 text-sm mt-1 truncate">{{ $item->nama }}</h3>
                            <div class="text-sm font-bold text-stone-800 mt-0.5">
                                {{ \Illuminate\Support\Number::currency($item->harga, 'IDR', 'id', 0) }}
                            </div>
                        </div>
                    </div>

                    {{-- Varian & Update Stok Cepat --}}
                    <div class="space-y-1.5 pt-2 border-t border-stone-100">
                        @foreach($item->varian as $varian)
                            <form method="POST" action="{{ route('portal.toko.varian.stok', $varian) }}"
                                  class="flex items-center justify-between gap-2 text-xs">
                                @csrf
                                <span class="text-stone-700 truncate">{{ $varian->ukuran }} &middot; {{ $varian->warna }}</span>
                                <div class="flex items-center gap-1 shrink-0">
                                    <input type="number" name="stok" value="{{ $varian->stok }}" min="0"
                                           class="w-16 px-2 py-1 bg-[#FAF8F5] border border-[#E7E2DA] rounded-lg text-xs text-center">
                                    <button type="submit" class="px-2 py-1 bg-stone-100 hover:bg-stone-200 text-stone-700 rounded-lg font-medium transition">
                                        Simpan
                                    </button>
                                </div>
                            </form>
                        @endforeach
                    </div>
                </div>

                <div class="pt-3 border-t border-stone-100 flex items-center justify-between text-xs">
                    <span class="text-stone-500">Total stok: <strong class="text-stone-800">{{ $item->stok }}</strong></span>
                    <form method="POST" action="{{ route('portal.toko.produk.toggle', $item) }}">
                        @csrf
                        <button type="submit"
                                class="px-3 py-1.5 rounded-lg border border-[#E7E2DA] font-medium transition {{ $item->tersedia ? 'text-stone-600 hover:bg-stone-100' : 'text-emerald-700 bg-emerald-50 border-emerald-200 hover:bg-emerald-100' }}">
                            {{ $item->tersedia ? 'Nonaktifkan' : 'Aktifkan' }}
                        </button>
                    </form>
                </div>
            </div>
        @empty
            <div class="sm:col-span-2 lg:col-span-3 bg-white border border-[#E7E2DA] rounded-2xl p-10 text-center text-stone-500 text-sm">
                <i data-lucide="shirt" class="w-8 h-8 mx-auto text-stone-300 mb-2"></i>
                <p>Belum ada baju yang sesuai filter ini.</p>
            </div>
        @endforelse
    </div>

    <div>
        {{ $produk->links() }}
    </div>
</div>

<script>
    let indeksVarian = 1;
    function tambahBarisVarian() {
        const wadah = document.getElementById('daftar-varian');
        const html = `
            <div class="grid grid-cols-12 gap-2 items-center varian-row">
                <div class="col-span-4 sm:col-span-3">
                    <input type="text" name="varian[${indeksVarian}][ukuran]" required placeholder="Ukuran"
                           class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                </div>
                <div class="col-span-4 sm:col-span-5">
                    <input type="text" name="varian[${indeksVarian}][warna]" required placeholder="Warna"
                           class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                </div>
                <div class="col-span-3">
                    <input type="number" name="varian[${indeksVarian}][stok]" value="10" min="0" required placeholder="Stok"
                           class="w-full px-3 py-2 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm">
                </div>
                <div class="col-span-1 text-right">
                    <button type="button" onclick="hapusBarisVarian(this)" title="Hapus varian"
                            class="p-2 text-stone-400 hover:text-red-600 transition">
                        <i data-lucide="trash-2" class="w-4 h-4"></i>
                    </button>
                </div>
            </div>`;
        wadah.insertAdjacentHTML('beforeend', html);
        indeksVarian++;
        if (window.lucide) lucide.createIcons();
    }

    function hapusBarisVarian(tombol) {
        const baris = document.querySelectorAll('#daftar-varian .varian-row');
        if (baris.length <= 1) return;
        tombol.closest('.varian-row').remove();
    }

    function geserFoto(tombol, arah) {
        const kotak = tombol.closest('[data-slider]');
        const daftar = JSON.parse(kotak.dataset.slider || '[]');
        if (daftar.length <= 1) return;
        let idx = (parseInt(kotak.dataset.index || '0', 10) + arah + daftar.length) % daftar.length;
        kotak.dataset.index = idx;
        kotak.querySelector('.slider-img').src = daftar[idx];
        const badge = kotak.querySelector('.slider-badge');
        if (badge) badge.textContent = `${idx + 1}/${daftar.length}`;
    }

    let daftarFotoTerpilih = [];

    function tambahFotoBaju(input) {
        const baru = Array.from(input.files || []);
        for (const file of baru) {
            if (daftarFotoTerpilih.length >= 8) break;
            daftarFotoTerpilih.push(file);
        }
        sinkronkanInputFoto();
    }

    function hapusFotoTerpilih(idx) {
        daftarFotoTerpilih.splice(idx, 1);
        sinkronkanInputFoto();
    }

    function sinkronkanInputFoto() {
        const input = document.getElementById('input-fotos');
        const dt = new DataTransfer();
        daftarFotoTerpilih.forEach((f) => dt.items.add(f));
        input.files = dt.files;
        renderPreviewFoto();
    }

    function renderPreviewFoto() {
        const wadah = document.getElementById('preview-fotos');
        wadah.innerHTML = '';

        daftarFotoTerpilih.forEach((file, idx) => {
            const url = URL.createObjectURL(file);
            const item = document.createElement('div');
            item.className = 'relative w-14 h-14 aspect-square rounded-xl overflow-hidden border border-[#E7E2DA] bg-stone-100 shrink-0 group';
            item.innerHTML = `
                <img src="${url}" alt="Preview ${idx + 1}" class="w-full h-full object-cover" onload="URL.revokeObjectURL('${url}')">
                <span class="absolute bottom-0.5 left-0.5 text-[9px] font-semibold px-1 rounded bg-stone-900/75 text-white">${idx === 0 ? 'Utama' : idx + 1}</span>
                <button type="button" onclick="hapusFotoTerpilih(${idx})" title="Hapus foto"
                        class="absolute top-0.5 right-0.5 w-4 h-4 rounded-full bg-stone-900/75 hover:bg-red-600 text-white flex items-center justify-center text-[10px] leading-none transition">&times;</button>
            `;
            wadah.appendChild(item);
        });

        if (daftarFotoTerpilih.length < 8) {
            const tombolTambah = document.createElement('button');
            tombolTambah.type = 'button';
            tombolTambah.title = 'Tambah foto baju';
            tombolTambah.onclick = () => document.getElementById('input-fotos').click();
            tombolTambah.className = 'w-14 h-14 aspect-square rounded-xl border-2 border-dashed border-amber-400 bg-amber-50/60 hover:bg-amber-100/70 text-amber-700 flex items-center justify-center transition shrink-0';
            tombolTambah.innerHTML = '<i data-lucide="plus" class="w-5 h-5"></i>';
            wadah.appendChild(tombolTambah);
        }

        if (window.lucide) lucide.createIcons();
    }
</script>
@endsection
