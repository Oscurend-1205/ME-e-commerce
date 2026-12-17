@extends('portal.layout')

@section('title', 'Portal Kurir — Toko ME')

@section('content')
<div class="space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-stone-900 tracking-tight flex items-center gap-2.5">
                <i data-lucide="truck" class="w-6 h-6 text-amber-600 anim-truck"></i>
                <span>Portal Kurir Lapangan</span>
            </h1>
            <p class="text-sm text-stone-600 mt-0.5">Daftar pengiriman aktif Toko ME &amp; konfirmasi paket diterima.</p>
        </div>

        <form method="GET" action="{{ route('portal.kurir') }}" class="flex flex-wrap items-center gap-2">
            <input type="hidden" name="tab" value="{{ $tab }}">
            <select name="kurir_id" onchange="this.form.submit()"
                    class="px-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500">
                <option value="0">Semua Kurir</option>
                @foreach($kurirs as $kurir)
                    <option value="{{ $kurir->id }}" @selected($kurirId === $kurir->id)>{{ $kurir->nama }}</option>
                @endforeach
            </select>
            <input type="text" name="cari" value="{{ $cari }}" placeholder="Resi / penerima / alamat..."
                   class="px-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500 w-48 sm:w-56">
            <button type="submit" class="px-3.5 py-2 bg-stone-900 text-white rounded-xl text-sm font-medium hover:bg-stone-800 transition">
                Filter
            </button>
        </form>
    </div>

    {{-- Tab Aktif vs Selesai --}}
    <div class="flex items-center gap-2 border-b border-[#E7E2DA] pb-3 text-sm">
        <a href="{{ route('portal.kurir', array_filter(['tab' => 'aktif', 'kurir_id' => $kurirId, 'cari' => $cari])) }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium transition {{ $tab === 'aktif' ? 'bg-amber-600 text-white' : 'bg-white text-stone-600 border border-[#E7E2DA] hover:bg-stone-50' }}">
            <i data-lucide="navigation" class="w-4 h-4"></i>
            <span>Perlu Diantar ({{ $jumlahAktif }})</span>
        </a>
        <a href="{{ route('portal.kurir', array_filter(['tab' => 'selesai', 'kurir_id' => $kurirId, 'cari' => $cari])) }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium transition {{ $tab === 'selesai' ? 'bg-stone-900 text-white' : 'bg-white text-stone-600 border border-[#E7E2DA] hover:bg-stone-50' }}">
            <i data-lucide="check-check" class="w-4 h-4"></i>
            <span>Selesai Hari Ini ({{ $jumlahSelesaiHariIni }})</span>
        </a>
    </div>

    {{-- Kartu Pengiriman --}}
    <div class="grid md:grid-cols-2 gap-4">
        @forelse($daftarPaket as $paket)
            <div class="bg-white border border-[#E7E2DA] rounded-2xl p-5 flex flex-col justify-between gap-4 shadow-xs">
                <div class="space-y-3">
                    <div class="flex items-center justify-between gap-2">
                        <div class="flex items-center gap-2">
                            <span class="font-mono text-sm font-semibold text-stone-900">{{ $paket->nomor_pesanan }}</span>
                            @if($paket->kurir)
                                <span class="text-xs px-2 py-0.5 rounded bg-stone-100 text-stone-700">{{ $paket->kurir->nama }}</span>
                            @endif
                        </div>
                        @if($paket->status === 'dikirim')
                            <span class="inline-flex items-center gap-1.5 text-xs font-medium text-blue-700 bg-blue-50 px-2.5 py-0.5 rounded-full">
                                <span class="w-1.5 h-1.5 rounded-full bg-blue-600 animate-pulse"></span>
                                Dalam Pengiriman
                            </span>
                        @else
                            <span class="inline-flex items-center gap-1 text-xs font-medium text-emerald-700 bg-emerald-50 px-2.5 py-0.5 rounded-full">
                                <i data-lucide="check" class="w-3 h-3"></i>
                                Selesai
                            </span>
                        @endif
                    </div>

                    @if($paket->nomor_resi)
                        <div class="flex items-center gap-2 text-xs text-stone-600 bg-stone-50 border border-stone-200/70 px-3 py-2 rounded-xl">
                            <i data-lucide="barcode" class="w-4 h-4 text-stone-400"></i>
                            <span>Resi:</span>
                            <span class="font-mono font-semibold text-stone-900">{{ $paket->nomor_resi }}</span>
                            <button type="button" data-salin="{{ $paket->nomor_resi }}" title="Salin nomor resi"
                                    class="ml-auto inline-flex items-center gap-1 px-2 py-1 rounded-lg text-[11px] font-medium text-stone-600 hover:bg-stone-200/70 transition">
                                <i data-lucide="copy" class="w-3.5 h-3.5"></i>
                                <span data-salin-label>Salin</span>
                            </button>
                        </div>
                    @endif

                    <div class="space-y-1 text-sm">
                        <div class="font-semibold text-stone-900 flex items-center gap-1.5">
                            <i data-lucide="user" class="w-4 h-4 text-stone-400"></i>
                            <span>{{ $paket->nama_penerima }}</span>
                        </div>
                        <div class="text-stone-600 text-xs leading-relaxed flex items-start gap-1.5">
                            <i data-lucide="map-pin" class="w-4 h-4 text-amber-600 shrink-0 mt-0.5"></i>
                            <span>{{ $paket->alamat }}</span>
                        </div>
                        <a href="https://www.google.com/maps/search/?api=1&query={{ urlencode($paket->alamat) }}"
                           target="_blank" rel="noopener noreferrer"
                           class="inline-flex items-center gap-1.5 text-xs font-medium text-amber-700 hover:text-amber-800 pl-5">
                            <i data-lucide="map" class="w-3.5 h-3.5"></i>
                            <span>Buka di Maps</span>
                        </a>
                        @if($paket->catatan)
                            <div class="text-xs text-amber-800 bg-amber-50 border border-amber-200/60 px-2.5 py-1.5 rounded-lg mt-1">
                                Catatan: {{ $paket->catatan }}
                            </div>
                        @endif
                    </div>

                    @php
                        $rute = $paket->rute_pemberhentian ?? [];
                        $indeksAktif = (int) ($paket->indeks_pemberhentian ?? 0);
                        $jumlahTitik = count($rute);
                        $diTitikAkhir = $jumlahTitik > 0 && $indeksAktif >= ($jumlahTitik - 1);
                        $titikBerikutnya = ($jumlahTitik > 0 && !$diTitikAkhir) ? ($rute[$indeksAktif + 1]['nama'] ?? 'Pemberhentian Berikutnya') : null;
                    @endphp

                    @if($jumlahTitik > 0)
                        <div class="bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl p-3 space-y-1.5">
                            <div class="text-[11px] font-semibold text-stone-500 uppercase tracking-wider flex items-center gap-1.5">
                                <i data-lucide="route" class="w-3.5 h-3.5 text-amber-600"></i>
                                <span>Rute Pemberhentian ({{ $indeksAktif + 1 }}/{{ $jumlahTitik }})</span>
                            </div>
                            <div class="space-y-1">
                                @foreach($rute as $idx => $titik)
                                    <div class="flex items-center gap-2 text-xs {{ $idx === $indeksAktif ? 'font-semibold text-amber-800' : ($idx < $indeksAktif ? 'text-emerald-700' : 'text-stone-400') }}">
                                        @if($idx < $indeksAktif)
                                            <i data-lucide="check-circle-2" class="w-3.5 h-3.5 shrink-0 text-emerald-600"></i>
                                        @elseif($idx === $indeksAktif)
                                            <span class="w-3.5 h-3.5 shrink-0 flex items-center justify-center">
                                                <span class="w-2 h-2 rounded-full bg-amber-600 animate-pulse"></span>
                                            </span>
                                        @else
                                            <span class="w-3.5 h-3.5 shrink-0 flex items-center justify-center">
                                                <span class="w-1.5 h-1.5 rounded-full bg-stone-300"></span>
                                            </span>
                                        @endif
                                        <span class="truncate">{{ $titik['nama'] ?? 'Pos ' . ($idx + 1) }}</span>
                                        @if(!empty($titik['waktu']))
                                            <span class="ml-auto text-[10px] text-stone-400 shrink-0">{{ $titik['waktu'] }}</span>
                                        @endif
                                    </div>
                                @endforeach
                            </div>
                        </div>
                    @endif
                </div>

                <div class="pt-3 border-t border-stone-100 flex flex-wrap items-center justify-between gap-2">
                    <a href="tel:{{ $paket->telepon_penerima }}"
                       class="inline-flex items-center gap-1.5 px-3.5 py-2.5 rounded-xl border border-[#E7E2DA] text-xs font-medium text-stone-700 hover:bg-stone-50 transition">
                        <i data-lucide="phone" class="w-3.5 h-3.5 text-emerald-600"></i>
                        <span>{{ $paket->telepon_penerima }}</span>
                    </a>

                    @if($paket->status === 'dikirim')
                        <div class="flex flex-wrap items-center gap-2">
                            @if(!$diTitikAkhir)
                                <form method="POST" action="{{ route('portal.kurir.lanjutkan', $paket) }}">
                                    @csrf
                                    <button type="submit"
                                            class="inline-flex items-center gap-1.5 px-4 py-2.5 bg-amber-600 hover:bg-amber-700 text-white rounded-xl text-xs font-medium transition shadow-xs">
                                        <i data-lucide="arrow-right-circle" class="w-4 h-4"></i>
                                        <span>Lanjutkan: {{ \Illuminate\Support\Str::limit($titikBerikutnya ?? 'Pos Berikutnya', 20) }}</span>
                                    </button>
                                </form>
                            @endif

                            <form method="POST" action="{{ route('portal.kurir.selesai', $paket) }}"
                                  onsubmit="return confirm('Pastikan paket {{ $paket->nomor_pesanan }} sudah diterima pelanggan. Lanjutkan?')">
                                @csrf
                                <button type="submit"
                                        class="inline-flex items-center gap-1.5 px-4 py-2.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-medium transition shadow-xs">
                                    <i data-lucide="check-circle-2" class="w-4 h-4"></i>
                                    <span>Tandai Selesai</span>
                                </button>
                            </form>
                        </div>
                    @endif
                </div>
            </div>
        @empty
            <div class="md:col-span-2 bg-white border border-[#E7E2DA] rounded-2xl p-10 text-center text-stone-500 text-sm">
                <i data-lucide="package-open" class="w-8 h-8 mx-auto text-stone-300 mb-2"></i>
                <p>Tidak ada paket pada daftar ini.</p>
            </div>
        @endforelse
    </div>

    <div>
        {{ $daftarPaket->links() }}
    </div>
</div>
@endsection

@push('scripts')
<script>
    document.addEventListener('click', function (e) {
        const tombol = e.target.closest('[data-salin]');
        if (!tombol) return;
        const label = tombol.querySelector('[data-salin-label]');
        const selesai = function (teks) {
            if (!label) return;
            label.textContent = teks;
            setTimeout(function () { label.textContent = 'Salin'; }, 1600);
        };
        if (navigator.clipboard && window.isSecureContext) {
            navigator.clipboard.writeText(tombol.dataset.salin)
                .then(function () { selesai('Tersalin'); })
                .catch(function () { selesai('Gagal'); });
        } else {
            // Cadangan untuk HTTP biasa / browser lama
            const t = document.createElement('textarea');
            t.value = tombol.dataset.salin;
            document.body.appendChild(t);
            t.select();
            let ok = false;
            try { ok = document.execCommand('copy'); } catch (err) {}
            t.remove();
            selesai(ok ? 'Tersalin' : 'Gagal');
        }
    });
</script>
@endpush
