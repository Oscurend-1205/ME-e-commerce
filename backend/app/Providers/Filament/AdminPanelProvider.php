<?php

namespace App\Providers\Filament;

use Filament\Http\Middleware\Authenticate;
use Filament\Http\Middleware\AuthenticateSession;
use Filament\Http\Middleware\DisableBladeIconComponents;
use Filament\Http\Middleware\DispatchServingFilamentEvent;
use Filament\Pages\Dashboard;
use Filament\Panel;
use Filament\PanelProvider;
use Filament\Support\Colors\Color;
use Filament\Support\Enums\Width;
use Filament\View\PanelsRenderHook;
use Filament\Tables\Table;
use Filament\Widgets\AccountWidget;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Illuminate\Routing\Middleware\SubstituteBindings;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\View\Middleware\ShareErrorsFromSession;

class AdminPanelProvider extends PanelProvider
{
    public function panel(Panel $panel): Panel
    {
        return $panel
            ->default()
            ->id('admin')
            ->path('admin')
            ->login()
            ->brandName('Admin Toko ME')
            ->brandLogo(asset('assets/logo.png'))
            ->brandLogoHeight('2rem')
            ->favicon(asset('assets/logo.png'))
            ->colors([
                'primary' => Color::Amber,
                'gray' => Color::Slate,
            ])
            // Konten memenuhi lebar layar: header dan isi sejajar kiri-kanan.
            ->maxContentWidth(Width::Full)
            ->sidebarWidth('15rem')
            ->unsavedChangesAlerts()
            ->renderHook(
                PanelsRenderHook::HEAD_END,
                fn (): string => '<link rel="stylesheet" href="' . asset('css/admin-panel.css')
                    . '?v=' . (@filemtime(public_path('css/admin-panel.css')) ?: 1) . '">',
            )
            // Urutan grup menu: pekerjaan harian di atas, konfigurasi di bawah.
            ->navigationGroups([
                'Transaksi',
                'Katalog',
                'Master Data',
                'Tampilan',
                'Pengaturan',
            ])
            ->sidebarCollapsibleOnDesktop()
            ->bootUsing(fn () => self::standarTabel())
            ->discoverResources(in: app_path('Filament/Resources'), for: 'App\Filament\Resources')
            ->discoverPages(in: app_path('Filament/Pages'), for: 'App\Filament\Pages')
            ->pages([
                Dashboard::class,
            ])
            ->discoverWidgets(in: app_path('Filament/Widgets'), for: 'App\Filament\Widgets')
            ->widgets([
                AccountWidget::class,
            ])
            ->middleware([
                EncryptCookies::class,
                AddQueuedCookiesToResponse::class,
                StartSession::class,
                AuthenticateSession::class,
                ShareErrorsFromSession::class,
                ValidateCsrfToken::class,
                SubstituteBindings::class,
                DisableBladeIconComponents::class,
                DispatchServingFilamentEvent::class,
            ])
            ->authMiddleware([
                Authenticate::class,
            ]);
    }

    /**
     * Standar tampilan semua tabel admin: format tanggal & Rupiah Indonesia,
     * baris belang, dan pilihan jumlah baris yang sama di setiap halaman.
     * Kolom cukup memakai ->dateTime() / ->date() / ->money() tanpa argumen format.
     */
    public static function standarTabel(): void
    {
        Table::configureUsing(fn (Table $table) => $table
            ->striped()
            ->defaultDateDisplayFormat('d M Y')
            ->defaultDateTimeDisplayFormat('d M Y H:i')
            ->defaultCurrency('IDR')
            ->defaultNumberLocale('id')
            ->paginationPageOptions([10, 25, 50, 100])
            ->defaultPaginationPageOption(25));
    }
}
