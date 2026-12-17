<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="theme-color" content="#FAF8F5">
    <title>@yield('title', 'Portal Operasional — Toko ME')</title>
    <link rel="icon" type="image/png" href="{{ asset('assets/logo.png') }}">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        body {
            background-color: #FAF8F5;
            color: #1C1917;
            font-family: ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
        }
        /* Animasi simbolis ringan tanpa membebani browser */
        @keyframes pulseRing {
            0%, 100% { transform: scale(1); opacity: 0.9; }
            50% { transform: scale(1.45); opacity: 0; }
        }
        @keyframes truckGlide {
            0%, 100% { transform: translateX(0px); }
            50% { transform: translateX(4px); }
        }
        @keyframes boxFloat {
            0%, 100% { transform: translateY(0px); }
            50% { transform: translateY(-3px); }
        }
        @keyframes toastSlide {
            from { opacity: 0; transform: translateY(-8px); }
            to { opacity: 1; transform: translateY(0); }
        }
        .anim-pulse-ring {
            animation: pulseRing 2s cubic-bezier(0.4, 0, 0.6, 1) infinite;
        }
        .anim-truck {
            animation: truckGlide 2.2s ease-in-out infinite;
        }
        .anim-box {
            animation: boxFloat 2.4s ease-in-out infinite;
        }
        .anim-toast {
            animation: toastSlide 0.25s ease-out forwards;
        }
        html { scroll-behavior: smooth; }
        /* Fokus keyboard yang jelas di semua tautan, tombol, dan isian */
        a:focus-visible, button:focus-visible, input:focus-visible,
        select:focus-visible, textarea:focus-visible, summary:focus-visible {
            outline: 2px solid #D97706;
            outline-offset: 2px;
        }
        /* Hormati pengguna yang mematikan animasi di perangkatnya */
        @media (prefers-reduced-motion: reduce) {
            *, *::before, *::after { animation: none !important; transition: none !important; scroll-behavior: auto !important; }
        }
    </style>
</head>
<body class="min-h-screen flex flex-col">
    <header class="bg-white border-b border-[#E7E2DA] sticky top-0 z-30">
        <div class="max-w-6xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-4">
            <div class="flex items-center gap-3">
                <a href="{{ route('portal.index') }}" class="flex items-center gap-2.5 group">
                    <img src="{{ asset('assets/logo.png') }}" alt="Logo Toko ME"
                         class="w-9 h-9 rounded-lg object-contain bg-white border border-[#E7E2DA] p-0.5 shadow-xs group-hover:scale-105 transition">
                    <div>
                        <div class="font-semibold text-stone-900 leading-tight">Toko ME</div>
                        <div class="text-[11px] text-stone-500 leading-tight">Operasional Toko &amp; Kurir</div>
                    </div>
                </a>
            </div>

            <nav class="flex items-center gap-1.5 sm:gap-2 text-sm">
                <a href="{{ route('portal.toko') }}"
                   @if(request()->routeIs('portal.toko*')) aria-current="page" @endif
                   class="inline-flex items-center gap-1.5 px-3 py-2 rounded-lg font-medium transition {{ request()->routeIs('portal.toko*') ? 'bg-amber-50 text-amber-800 border border-amber-200' : 'text-stone-600 hover:bg-stone-100' }}">
                    <i data-lucide="store" class="w-4 h-4"></i>
                    <span>Toko</span>
                </a>
                <a href="{{ route('portal.kurir') }}"
                   @if(request()->routeIs('portal.kurir*')) aria-current="page" @endif
                   class="inline-flex items-center gap-1.5 px-3 py-2 rounded-lg font-medium transition {{ request()->routeIs('portal.kurir*') ? 'bg-amber-50 text-amber-800 border border-amber-200' : 'text-stone-600 hover:bg-stone-100' }}">
                    <i data-lucide="truck" class="w-4 h-4"></i>
                    <span>Kurir</span>
                </a>
                @if(strtolower((string) auth()->user()?->email) === 'admin@toko-me.test')
                    <a href="/admin"
                       class="hidden sm:inline-flex items-center gap-1.5 px-3 py-2 rounded-lg font-medium text-stone-600 hover:bg-stone-100 transition">
                        <i data-lucide="layout-dashboard" class="w-4 h-4"></i>
                        <span>Admin</span>
                    </a>
                @endif
                <form method="POST" action="{{ route('portal.logout') }}" class="inline">
                    @csrf
                    <button type="submit"
                            class="inline-flex items-center gap-1.5 px-3 py-2 rounded-lg font-medium text-stone-500 hover:text-red-700 hover:bg-red-50 transition">
                        <i data-lucide="log-out" class="w-4 h-4"></i>
                        <span class="hidden sm:inline">Keluar</span>
                    </button>
                </form>
            </nav>
        </div>
    </header>

    <main class="flex-1 max-w-6xl w-full mx-auto px-4 sm:px-6 py-6 sm:py-8">
        @if(session('success'))
            <div class="mb-5 flex items-center gap-2.5 bg-emerald-50 border border-emerald-200 text-emerald-900 px-4 py-3 rounded-xl text-sm anim-toast">
                <i data-lucide="check-circle-2" class="w-5 h-5 text-emerald-600 shrink-0"></i>
                <span>{{ session('success') }}</span>
            </div>
        @endif

        @if(session('error'))
            <div class="mb-5 flex items-center gap-2.5 bg-red-50 border border-red-200 text-red-900 px-4 py-3 rounded-xl text-sm anim-toast">
                <i data-lucide="alert-circle" class="w-5 h-5 text-red-600 shrink-0"></i>
                <span>{{ session('error') }}</span>
            </div>
        @endif

        @if($errors->any())
            <div class="mb-5 bg-red-50 border border-red-200 text-red-900 px-4 py-3 rounded-xl text-sm anim-toast">
                <div class="font-medium flex items-center gap-2 mb-1">
                    <i data-lucide="alert-triangle" class="w-4 h-4 text-red-600"></i>
                    <span>Periksa kembali input Anda:</span>
                </div>
                <ul class="list-disc list-inside text-xs space-y-0.5">
                    @foreach($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif

        @yield('content')
    </main>

    <footer class="border-t border-[#E7E2DA] bg-white/60 py-4 text-center text-xs text-stone-500">
        Toko ME &middot; Portal Operasional Harian &middot; {{ auth()->user()->name ?? 'Petugas' }}
    </footer>

    <script>
        if (window.lucide) {
            lucide.createIcons();
        }

        // Cegah kirim ganda: setelah form POST dikirim, tombolnya dikunci sampai halaman berpindah.
        // Form yang dibatalkan (mis. konfirmasi "Batal") tidak terkunci.
        document.addEventListener('submit', function (e) {
            const form = e.target;
            if (e.defaultPrevented || (form.method || '').toLowerCase() !== 'post') return;
            if (form.dataset.terkirim === '1') { e.preventDefault(); return; }
            form.dataset.terkirim = '1';
            form.querySelectorAll('button[type="submit"]').forEach(function (b) {
                b.disabled = true;
                b.classList.add('opacity-60', 'cursor-wait');
            });
        });
        // Tombol "Kembali" browser memulihkan halaman dari cache: buka kunci lagi.
        window.addEventListener('pageshow', function (e) {
            if (!e.persisted) return;
            document.querySelectorAll('form[data-terkirim]').forEach(function (f) {
                delete f.dataset.terkirim;
                f.querySelectorAll('button[type="submit"]').forEach(function (b) {
                    b.disabled = false;
                    b.classList.remove('opacity-60', 'cursor-wait');
                });
            });
        });
    </script>
    @stack('scripts')
</body>
</html>
