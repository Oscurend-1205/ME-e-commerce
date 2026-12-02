<?php

namespace App\Filament\Support;

use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Notifications\Notification;

/**
 * Tombol hapus Filament untuk Produk/VarianProduk: tampilkan notifikasi yang jelas
 * alih-alih halaman galat ketika data masih dipakai pesanan aktif.
 * Pengaman sebenarnya ada di event model (ProdukTerpakaiException); ini hanya untuk UX.
 */
class CegahHapusTerpakai
{
    public static function aksi(DeleteAction $aksi): DeleteAction
    {
        return $aksi->before(function (DeleteAction $action, $record): void {
            if ($record->terpakaiPesananAktif()) {
                self::beriTahu('Data ini masih ada di pesanan yang sedang berjalan. Tunggu pesanan selesai/dibatalkan, atau nonaktifkan produk.');
                $action->cancel();
            }
        });
    }

    public static function aksiMassal(DeleteBulkAction $aksi): DeleteBulkAction
    {
        return $aksi->before(function (DeleteBulkAction $action, $records): void {
            $jumlahTerpakai = collect($records)->filter(fn ($record) => $record->terpakaiPesananAktif())->count();

            if ($jumlahTerpakai > 0) {
                self::beriTahu("{$jumlahTerpakai} data terpilih masih ada di pesanan yang sedang berjalan. Tidak ada yang dihapus.");
                $action->cancel();
            }
        });
    }

    private static function beriTahu(string $pesan): void
    {
        Notification::make()
            ->title('Tidak dapat dihapus')
            ->body($pesan)
            ->danger()
            ->send();
    }
}
