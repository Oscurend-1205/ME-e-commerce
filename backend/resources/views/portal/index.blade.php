@extends('portal.layout')

@section('title', 'Pilih Peran — Toko ME')

@section('content')
<div class="max-w-3xl mx-auto py-4 sm:py-8">
    <div class="mb-8">
        <div class="inline-flex items-center gap-2 text-xs font-medium text-amber-800 bg-amber-50 border border-amber-200 px-3 py-1 rounded-full mb-3">
            <span class="relative flex h-2 w-2">
                <span class="anim-pulse-ring absolute inline-flex h-full w-full rounded-full bg-amber-500 opacity-75"></span>
                <span class="relative inline-flex rounded-full h-2 w-2 bg-amber-600"></span>
            </span>
            <span>Operasional Toko ME Aktif</span>
        </div>
        <h1 class="text-2xl sm:text-3xl font-bold text-stone-900 tracking-tight">Halo, {{ auth()->user()->name ?? 'Tim ME' }}</h1>
        <p class="text-stone-600 mt-1 text-sm sm:text-base">Pilih mode kerja sesuai tugas Anda saat ini.</p>
    </div>

    <div class="grid sm:grid-cols-2 gap-4">
        <a href="{{ route('portal.toko') }}"
           class="group bg-white border border-[#E7E2DA] hover:border-amber-500 rounded-2xl p-6 transition shadow-xs hover:shadow-md flex flex-col justify-between">
            <div>
                <div class="w-12 h-12 rounded-xl bg-amber-50 border border-amber-200 text-amber-700 flex items-center justify-center mb-4 group-hover:scale-105 transition">
                    <i data-lucide="package-check" class="w-6 h-6 anim-box"></i>
                </div>
                <h2 class="text-lg font-semibold text-stone-900 flex items-center justify-between">
                    <span>Portal Toko ME</span>
                    <i data-lucide="arrow-right" class="w-4 h-4 text-stone-400 group-hover:text-amber-600 group-hover:translate-x-1 transition"></i>
                </h2>
                <p class="text-sm text-stone-600 mt-1.5 leading-relaxed">
                    Terima pesanan masuk, kemas barang, pilih kurir, dan input nomor resi pengiriman.
                </p>
            </div>
            <div class="mt-5 pt-4 border-t border-stone-100 flex items-center justify-between text-xs">
                <span class="text-stone-500">Menunggu tindakan</span>
                <span class="font-semibold px-2.5 py-0.5 rounded-full {{ $perluAksi > 0 ? 'bg-amber-100 text-amber-800' : 'bg-stone-100 text-stone-600' }}">
                    {{ $perluAksi }} pesanan
                </span>
            </div>
        </a>

        <a href="{{ route('portal.kurir') }}"
           class="group bg-white border border-[#E7E2DA] hover:border-amber-500 rounded-2xl p-6 transition shadow-xs hover:shadow-md flex flex-col justify-between">
            <div>
                <div class="w-12 h-12 rounded-xl bg-stone-100 border border-stone-200 text-stone-800 flex items-center justify-center mb-4 group-hover:scale-105 transition">
                    <i data-lucide="truck" class="w-6 h-6 anim-truck"></i>
                </div>
                <h2 class="text-lg font-semibold text-stone-900 flex items-center justify-between">
                    <span>Portal Kurir</span>
                    <i data-lucide="arrow-right" class="w-4 h-4 text-stone-400 group-hover:text-amber-600 group-hover:translate-x-1 transition"></i>
                </h2>
                <p class="text-sm text-stone-600 mt-1.5 leading-relaxed">
                    Lihat daftar paket aktif di lapangan, cek alamat &amp; kontak penerima, lalu tandai selesai antar.
                </p>
            </div>
            <div class="mt-5 pt-4 border-t border-stone-100 flex items-center justify-between text-xs">
                <span class="text-stone-500">Paket dalam pengiriman</span>
                <span class="font-semibold px-2.5 py-0.5 rounded-full {{ $sedangDikirim > 0 ? 'bg-blue-50 text-blue-700' : 'bg-stone-100 text-stone-600' }}">
                    {{ $sedangDikirim }} paket
                </span>
            </div>
        </a>
    </div>

    @if(strtolower((string) auth()->user()?->email) === 'admin@toko-me.test')
        <div class="mt-6 bg-white border border-[#E7E2DA] rounded-xl p-4 flex items-center justify-between gap-4">
            <div class="flex items-center gap-3 text-sm text-stone-600">
                <i data-lucide="settings-2" class="w-4 h-4 text-stone-400 shrink-0"></i>
                <span>Perlu kelola katalog produk, banner, atau pengaturan toko?</span>
            </div>
            <a href="/admin" class="text-sm font-medium text-amber-700 hover:text-amber-800 whitespace-nowrap">
                Buka Admin &rarr;
            </a>
        </div>
    @endif
</div>
@endsection
