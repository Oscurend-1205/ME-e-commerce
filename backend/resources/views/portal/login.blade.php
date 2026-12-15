<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Masuk — Toko ME</title>
    <link rel="icon" type="image/png" href="{{ asset('assets/logo.png') }}">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        body {
            background-color: #FAF8F5;
            color: #1C1917;
            font-family: ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
        }
        @keyframes softFloat {
            0%, 100% { transform: translateY(0px); }
            50% { transform: translateY(-4px); }
        }
        .anim-float {
            animation: softFloat 3s ease-in-out infinite;
        }
    </style>
</head>
<body class="min-h-screen flex items-center justify-center px-4 py-10">
    <div class="w-full max-w-md">
        <div class="text-center mb-7">
            <img src="{{ asset('assets/logo.png') }}" alt="Logo Toko ME"
                 class="w-16 h-16 rounded-2xl object-contain bg-white border border-[#E7E2DA] p-1.5 shadow-sm mx-auto mb-4 anim-float">
            <h1 class="text-2xl font-bold text-stone-900 tracking-tight">Masuk ke Toko ME</h1>
            <p class="text-sm text-stone-600 mt-1">Portal operasional toko &amp; pengiriman kurir</p>
        </div>

        <div class="bg-white border border-[#E7E2DA] rounded-2xl p-6 sm:p-7 shadow-xs">
            @if($errors->any())
                <div class="mb-5 flex items-start gap-2.5 bg-red-50 border border-red-200 text-red-900 px-3.5 py-3 rounded-xl text-sm">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-600 shrink-0 mt-0.5"></i>
                    <span>{{ $errors->first() }}</span>
                </div>
            @endif

            <form method="POST" action="{{ route('login.post') }}" class="space-y-4">
                @csrf

                <div>
                    <label for="email" class="block text-sm font-medium text-stone-700 mb-1.5">Email</label>
                    <div class="relative">
                        <i data-lucide="mail" class="w-4 h-4 text-stone-400 absolute left-3.5 top-1/2 -translate-y-1/2"></i>
                        <input id="email" type="email" name="email" value="{{ old('email') }}" required autofocus
                               placeholder="nama@contoh.com"
                               class="w-full pl-10 pr-3.5 py-2.5 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm text-stone-900 focus:bg-white focus:outline-none focus:border-amber-500 transition">
                    </div>
                </div>

                <div>
                    <label for="password" class="block text-sm font-medium text-stone-700 mb-1.5">Password</label>
                    <div class="relative">
                        <i data-lucide="lock" class="w-4 h-4 text-stone-400 absolute left-3.5 top-1/2 -translate-y-1/2"></i>
                        <input id="password" type="password" name="password" required
                               placeholder="••••••••"
                               class="w-full pl-10 pr-3.5 py-2.5 bg-[#FAF8F5] border border-[#E7E2DA] rounded-xl text-sm text-stone-900 focus:bg-white focus:outline-none focus:border-amber-500 transition">
                    </div>
                </div>

                <label class="flex items-center gap-2 text-sm text-stone-600 cursor-pointer select-none">
                    <input type="checkbox" name="remember" value="1" @checked(old('remember'))
                           class="rounded border-stone-300 text-amber-600 focus:ring-amber-500">
                    <span>Ingat saya di perangkat ini</span>
                </label>

                <button type="submit"
                        class="w-full inline-flex items-center justify-center gap-2 py-2.5 px-4 bg-amber-600 hover:bg-amber-700 text-white font-semibold rounded-xl text-sm transition shadow-xs">
                    <i data-lucide="log-in" class="w-4 h-4"></i>
                    <span>Masuk</span>
                </button>
            </form>
        </div>

        <p class="text-center text-xs text-stone-500 mt-6">
            Toko ME &middot; Sistem Operasional Terpadu
        </p>
    </div>

    <script>
        if (window.lucide) {
            lucide.createIcons();
        }
    </script>
</body>
</html>
