<?php

namespace App\Filament\Widgets;

use App\Filament\Resources\Pesanans\PesananResource;
use App\Filament\Resources\ReturPesanans\ReturPesananResource;
use App\Filament\Resources\VarianProduks\VarianProdukResource;
use App\Models\Pesanan;
use App\Models\ReturPesanan;
use App\Models\VarianProduk;
use App\Support\StatusPesanan;
use Filament\Support\Icons\Heroicon;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Number;

/**
 * Ringkasan harian di dashboard admin: pendapatan, pesanan yang perlu ditindak,
 * retur yang menunggu keputusan, dan varian yang stoknya menipis.
 */
class RingkasanToko extends StatsOverviewWidget
{
    /** Batas stok varian yang dianggap menipis. */
    public const BATAS_STOK_MENIPIS = 5;

    protected static ?int $sort = 1;

    protected ?string $heading = 'Ringkasan Toko';

    protected ?string $pollingInterval = '60s';

    protected function getStats(): array
    {
        $pendapatanBulanIni = (int) Pesanan::whereIn('status', StatusPesanan::DIHITUNG_PENDAPATAN)
            ->where('created_at', '>=', now()->startOfMonth())
            ->sum('total');

        $pesananHariIni = Pesanan::whereDate('created_at', today())->count();
        $perluTindakan = Pesanan::whereIn('status', StatusPesanan::PERLU_TINDAKAN)->count();
        $returDiajukan = ReturPesanan::where('status', 'diajukan')->count();
        $stokMenipis = VarianProduk::where('stok', '<=', self::BATAS_STOK_MENIPIS)->count();

        return [
            Stat::make('Pendapatan bulan ini', Number::currency($pendapatanBulanIni, 'IDR', 'id', 0))
                ->description('Pesanan dibayar hingga selesai')
                ->icon(Heroicon::OutlinedBanknotes)
                ->color('success'),
            Stat::make('Pesanan hari ini', (string) $pesananHariIni)
                ->description('Semua status')
                ->icon(Heroicon::OutlinedShoppingBag)
                ->url(PesananResource::getUrl()),
            Stat::make('Perlu ditindak', (string) $perluTindakan)
                ->description('Verifikasi, konfirmasi, kemas, kirim')
                ->icon(Heroicon::OutlinedClipboardDocumentList)
                ->color($perluTindakan > 0 ? 'warning' : 'gray')
                ->url(PesananResource::getUrl()),
            Stat::make('Retur menunggu keputusan', (string) $returDiajukan)
                ->icon(Heroicon::OutlinedArrowUturnLeft)
                ->color($returDiajukan > 0 ? 'warning' : 'gray')
                ->url(ReturPesananResource::getUrl()),
            Stat::make('Varian stok menipis', (string) $stokMenipis)
                ->description('Stok ≤ ' . self::BATAS_STOK_MENIPIS)
                ->icon(Heroicon::OutlinedExclamationTriangle)
                ->color($stokMenipis > 0 ? 'danger' : 'gray')
                ->url(VarianProdukResource::getUrl()),
        ];
    }
}
