@extends('portal.layout')

@section('title', 'Portal Toko ME — Kelola Pesanan')

@section('content')
<div class="space-y-6">
    {{-- Sub-navigasi Portal Toko --}}
    <div class="flex items-center gap-2 border-b border-[#E7E2DA] pb-3 text-sm">
        <a href="{{ route('portal.toko') }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium bg-stone-900 text-white">
            <i data-lucide="clipboard-list" class="w-4 h-4"></i>
            <span>Pesanan Masuk</span>
        </a>
        <a href="{{ route('portal.toko.produk') }}"
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium bg-white text-stone-600 border border-[#E7E2DA] hover:bg-stone-50 transition">
            <i data-lucide="shirt" class="w-4 h-4 text-amber-600"></i>
            <span>Katalog &amp; Input Baju</span>
        </a>
    </div>

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-stone-900 tracking-tight flex items-center gap-2.5">
                <i data-lucide="store" class="w-6 h-6 text-amber-600"></i>
                <span>Operasional Toko ME</span>
            </h1>
            <p class="text-sm text-stone-600 mt-0.5">Konfirmasi pesanan masuk, kemas barang, dan serahkan ke kurir.</p>
        </div>

        <form method="GET" action="{{ route('portal.toko') }}" class="flex items-center gap-2">
            @if($filterStatus)
                <input type="hidden" name="status" value="{{ $filterStatus }}">
            @endif
            <div class="relative">
                <i data-lucide="search" class="w-4 h-4 text-stone-400 absolute left-3 top-1/2 -translate-y-1/2"></i>
                <input type="text" name="cari" value="{{ $cari }}" placeholder="Cari no. pesanan / resi..."
                       class="pl-9 pr-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500 w-56 sm:w-64">
            </div>
            <button type="submit" class="px-3.5 py-2 bg-stone-900 text-white rounded-xl text-sm font-medium hover:bg-stone-800 transition">
                Cari
            </button>
        </form>
    </div>

    {{-- Ringkasan Harian --}}
    <div class="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
        <a href="{{ route('portal.toko', ['status' => 'perlu_aksi']) }}"
           class="bg-white border border-[#E7E2DA] hover:border-amber-400 rounded-2xl p-4 transition">
            <div class="flex items-center justify-between text-xs text-stone-500 mb-2">
                <span>Perlu Aksi</span>
                @if($ringkasan['perlu_aksi'] > 0)
                    <span class="relative flex h-2.5 w-2.5">
                        <span class="anim-pulse-ring absolute inline-flex h-full w-full rounded-full bg-amber-500 opacity-75"></span>
                        <span class="relative inline-flex rounded-full h-2.5 w-2.5 bg-amber-600"></span>
                    </span>
                @else
                    <i data-lucide="inbox" class="w-4 h-4 text-stone-400"></i>
                @endif
            </div>
            <div class="text-2xl font-bold text-stone-900">{{ $ringkasan['perlu_aksi'] }}</div>
        </a>

        <a href="{{ route('portal.toko', ['status' => 'diproses']) }}"
           class="bg-white border border-[#E7E2DA] hover:border-amber-400 rounded-2xl p-4 transition">
            <div class="flex items-center justify-between text-xs text-stone-500 mb-2">
                <span>Sedang Dikemas</span>
                <i data-lucide="package" class="w-4 h-4 text-amber-600 {{ $ringkasan['diproses'] > 0 ? 'anim-box' : '' }}"></i>
            </div>
            <div class="text-2xl font-bold text-stone-900">{{ $ringkasan['diproses'] }}</div>
        </a>

        <a href="{{ route('portal.toko', ['status' => 'dikirim']) }}"
           class="bg-white border border-[#E7E2DA] hover:border-amber-400 rounded-2xl p-4 transition">
            <div class="flex items-center justify-between text-xs text-stone-500 mb-2">
                <span>Dalam Pengiriman</span>
                <i data-lucide="truck" class="w-4 h-4 text-blue-600 {{ $ringkasan['dikirim'] > 0 ? 'anim-truck' : '' }}"></i>
            </div>
            <div class="text-2xl font-bold text-stone-900">{{ $ringkasan['dikirim'] }}</div>
        </a>

        <a href="{{ route('portal.toko', ['status' => 'selesai']) }}"
           class="bg-white border border-[#E7E2DA] hover:border-amber-400 rounded-2xl p-4 transition">
            <div class="flex items-center justify-between text-xs text-stone-500 mb-2">
                <span>Selesai Hari Ini</span>
                <i data-lucide="check-circle-2" class="w-4 h-4 text-emerald-600"></i>
            </div>
            <div class="text-2xl font-bold text-stone-900">{{ $ringkasan['selesai_hari_ini'] }}</div>
        </a>
    </div>

    {{-- Filter Pills --}}
    <div class="flex items-center gap-2 overflow-x-auto pb-1 text-xs sm:text-sm">
        @php
            $tabs = [
                '' => 'Semua Pesanan',
                'perlu_aksi' => 'Perlu Diproses',
                'diproses' => 'Siap Kirim / Dikemas',
                'dikirim' => 'Dikirim',
                'selesai' => 'Selesai',
                'dibatalkan' => 'Dibatalkan',
            ];
        @endphp
        @foreach($tabs as $key => $label)
            <a href="{{ route('portal.toko', array_filter(['status' => $key, 'cari' => $cari])) }}"
               class="px-3.5 py-1.5 rounded-full border whitespace-nowrap font-medium transition {{ $filterStatus === $key ? 'bg-stone-900 text-white border-stone-900' : 'bg-white text-stone-600 border-[#E7E2DA] hover:bg-stone-100' }}">
                {{ $label }}
            </a>
        @endforeach
    </div>

    {{-- Daftar Pesanan --}}
    <div class="space-y-4">
        @forelse($pesanan as $item)
            @php
                $langkah = match($item->status) {
                    'menunggu_pembayaran', 'menunggu_verifikasi', 'menunggu_konfirmasi', 'dibayar' => 1,
                    'diproses' => 2,
                    'dikirim' => 3,
                    'selesai' => 4,
                    default => 0,
                };
            @endphp
            <div class="bg-white border border-[#E7E2DA] rounded-2xl p-5 shadow-xs">
                <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-stone-100">
                    <div class="flex items-center gap-3">
                        <span class="font-mono text-sm font-semibold text-stone-900">{{ $item->nomor_pesanan }}</span>
                        <span class="text-xs px-2.5 py-0.5 rounded-full font-medium
                            {{ match($item->status) {
                                'selesai' => 'bg-emerald-50 text-emerald-700 border border-emerald-200',
                                'dikirim' => 'bg-blue-50 text-blue-700 border border-blue-200',
                                'diproses' => 'bg-amber-50 text-amber-800 border border-amber-200',
                                'dibatalkan' => 'bg-red-50 text-red-700 border border-red-200',
                                default => 'bg-stone-100 text-stone-700 border border-stone-200',
                            } }}">
                            {{ \App\Support\StatusPesanan::label($item->status) }}
                        </span>
                    </div>
                    <div class="text-sm text-stone-600 flex items-center gap-4">
                        <span>{{ $item->created_at?->translatedFormat('d M Y, H:i') }}</span>
                        <span class="font-semibold text-stone-900">
                            {{ \Illuminate\Support\Number::currency($item->total, 'IDR', 'id', 0) }}
                        </span>
                    </div>
                </div>

                {{-- Progress Simbolis --}}
                @if($langkah > 0)
                    <div class="grid grid-cols-4 gap-2 py-3 text-[11px] text-stone-500">
                        <div class="flex items-center gap-1.5 {{ $langkah >= 1 ? 'text-amber-700 font-medium' : '' }}">
                            <i data-lucide="receipt" class="w-3.5 h-3.5"></i>
                            <span>Masuk</span>
                        </div>
                        <div class="flex items-center gap-1.5 {{ $langkah >= 2 ? 'text-amber-700 font-medium' : '' }}">
                            <i data-lucide="package" class="w-3.5 h-3.5 {{ $langkah === 2 ? 'anim-box' : '' }}"></i>
                            <span>Dikemas</span>
                        </div>
                        <div class="flex items-center gap-1.5 {{ $langkah >= 3 ? 'text-blue-700 font-medium' : '' }}">
                            <i data-lucide="truck" class="w-3.5 h-3.5 {{ $langkah === 3 ? 'anim-truck' : '' }}"></i>
                            <span>Dikirim</span>
                        </div>
                        <div class="flex items-center gap-1.5 {{ $langkah >= 4 ? 'text-emerald-700 font-medium' : '' }}">
                            <i data-lucide="check-circle" class="w-3.5 h-3.5"></i>
                            <span>Selesai</span>
                        </div>
                    </div>
                @endif

                <div class="grid md:grid-cols-2 gap-4 pt-2 text-sm">
                    <div class="space-y-1">
                        <div class="text-xs font-medium text-stone-400 uppercase tracking-wider">Penerima</div>
                        <div class="font-medium text-stone-900">{{ $item->nama_penerima }} &middot; {{ $item->telepon_penerima }}</div>
                        <div class="text-stone-600 text-xs leading-relaxed">{{ $item->alamat }}</div>
                        @if($item->kurir || $item->nomor_resi)
                            <div class="pt-1 flex items-center gap-2 text-xs text-stone-700">
                                <i data-lucide="tag" class="w-3.5 h-3.5 text-stone-400"></i>
                                <span>{{ $item->kurir->nama ?? 'Kurir' }}</span>
                                @if($item->nomor_resi)
                                    <span class="font-mono bg-stone-100 px-2 py-0.5 rounded">{{ $item->nomor_resi }}</span>
                                @endif
                            </div>
                        @endif
                    </div>

                    <div class="space-y-1">
                        <div class="text-xs font-medium text-stone-400 uppercase tracking-wider">Item Pesanan</div>
                        <ul class="space-y-1 text-xs text-stone-700">
                            @foreach($item->detail as $detail)
                                <li class="flex justify-between gap-2">
                                    <span>{{ $detail->nama_produk ?? $detail->varian?->produk?->nama ?? 'Produk' }} ({{ $detail->qty }}x)</span>
                                    <span class="text-stone-500">{{ \Illuminate\Support\Number::currency($detail->subtotal, 'IDR', 'id', 0) }}</span>
                                </li>
                            @endforeach
                        </ul>
                    </div>
                </div>

                {{-- Aksi Kontekstual Toko --}}
                @if(in_array($item->status, ['menunggu_verifikasi', 'menunggu_konfirmasi', 'dibayar'], true))
                    <div class="mt-4 pt-4 border-t border-stone-100 flex flex-wrap items-center justify-end gap-2">
                        <form method="POST" action="{{ route('portal.toko.status', $item) }}">
                            @csrf
                            <input type="hidden" name="status" value="diproses">
                            <button type="submit"
                                    class="inline-flex items-center gap-1.5 px-4 py-2 bg-amber-600 hover:bg-amber-700 text-white rounded-xl text-sm font-medium transition">
                                <i data-lucide="package-check" class="w-4 h-4"></i>
                                <span>Konfirmasi &amp; Kemas</span>
                            </button>
                        </form>
                    </div>
                @elseif($item->status === 'diproses')
                    <form method="POST" action="{{ route('portal.toko.status', $item) }}"
                          class="mt-4 pt-4 border-t border-stone-100 flex flex-col sm:flex-row items-stretch sm:items-center justify-end gap-2">
                        @csrf
                        <input type="hidden" name="status" value="dikirim">
                        <select name="kurir_id" class="px-3 py-2 bg-stone-50 border border-[#E7E2DA] rounded-xl text-sm">
                            @foreach($kurirs as $kurir)
                                <option value="{{ $kurir->id }}" @selected($item->kurir_id === $kurir->id)>
                                    {{ $kurir->nama }}
                                </option>
                            @endforeach
                        </select>
                        <input type="text" name="nomor_resi" required placeholder="Masukkan nomor resi..."
                               value="{{ $item->nomor_resi }}"
                               class="px-3 py-2 bg-white border border-[#E7E2DA] rounded-xl text-sm focus:outline-none focus:border-amber-500">
                        <button type="submit"
                                class="inline-flex items-center justify-center gap-1.5 px-4 py-2 bg-stone-900 hover:bg-stone-800 text-white rounded-xl text-sm font-medium transition">
                            <i data-lucide="send" class="w-4 h-4"></i>
                            <span>Kirim ke Kurir</span>
                        </button>
                    </form>
                @endif
            </div>
        @empty
            <div class="bg-white border border-[#E7E2DA] rounded-2xl p-10 text-center text-stone-500 text-sm">
                <i data-lucide="inbox" class="w-8 h-8 mx-auto text-stone-300 mb-2"></i>
                <p>Belum ada pesanan yang sesuai filter ini.</p>
            </div>
        @endforelse
    </div>

    <div>
        {{ $pesanan->links() }}
    </div>
</div>
@endsection
