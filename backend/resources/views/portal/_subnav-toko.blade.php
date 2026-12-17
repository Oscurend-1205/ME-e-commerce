{{-- Sub-navigasi Portal Toko. Pakai: @include('portal._subnav-toko', ['aktif' => 'pesanan'|'produk']) --}}
@php
    $menuToko = [
        'pesanan' => ['route' => 'portal.toko', 'ikon' => 'clipboard-list', 'label' => 'Pesanan Masuk'],
        'produk' => ['route' => 'portal.toko.produk', 'ikon' => 'shirt', 'label' => 'Katalog & Input Baju'],
    ];
@endphp
<nav class="flex items-center gap-2 border-b border-[#E7E2DA] pb-3 text-sm overflow-x-auto" aria-label="Menu Portal Toko">
    @foreach($menuToko as $kunci => $menu)
        <a href="{{ route($menu['route']) }}"
           @if($aktif === $kunci) aria-current="page" @endif
           class="inline-flex items-center gap-2 px-4 py-2 rounded-xl font-medium whitespace-nowrap transition {{ $aktif === $kunci ? 'bg-stone-900 text-white' : 'bg-white text-stone-600 border border-[#E7E2DA] hover:bg-stone-50' }}">
            <i data-lucide="{{ $menu['ikon'] }}" class="w-4 h-4 {{ $aktif === $kunci ? 'text-amber-400' : 'text-amber-600' }}"></i>
            <span>{{ $menu['label'] }}</span>
        </a>
    @endforeach
</nav>
