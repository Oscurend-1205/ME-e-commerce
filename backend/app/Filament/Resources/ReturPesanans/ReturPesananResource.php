<?php

namespace App\Filament\Resources\ReturPesanans;

use App\Filament\Resources\ReturPesanans\Pages\ListReturPesanans;
use App\Models\ReturPesanan;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

/**
 * Retur & refund: admin meninjau pengajuan pelanggan, menerima barang kembali
 * (stok otomatis dikembalikan), lalu mencatat transfer dana ke rekening pelanggan.
 */
class ReturPesananResource extends Resource
{
    protected static ?string $model = ReturPesanan::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedArrowUturnLeft;

    protected static string|\UnitEnum|null $navigationGroup = 'Transaksi';

    protected static ?int $navigationSort = 2;

    protected static ?string $modelLabel = 'Retur';

    protected static ?string $pluralModelLabel = 'Retur & Refund';

    public static function getNavigationBadge(): ?string
    {
        $jumlah = ReturPesanan::where('status', 'diajukan')->count();

        return $jumlah > 0 ? (string) $jumlah : null;
    }

    public static function getNavigationBadgeColor(): ?string
    {
        return 'warning';
    }

    public static function getNavigationBadgeTooltip(): ?string
    {
        return 'Retur menunggu keputusan';
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('pesanan.nomor_pesanan')
                    ->label('Nomor Pesanan')
                    ->searchable()
                    ->copyable(),
                TextColumn::make('pelanggan.nama')
                    ->label('Pelanggan')
                    ->placeholder('-')
                    ->searchable(),
                TextColumn::make('alasan')
                    ->label('Alasan')
                    ->formatStateUsing(fn (?string $state): string => ReturPesanan::ALASAN[$state] ?? (string) $state)
                    ->description(fn (ReturPesanan $record): string => str($record->keterangan)->limit(60)),
                TextColumn::make('status')
                    ->label('Status')
                    ->badge()
                    ->formatStateUsing(fn (?string $state): string => ReturPesanan::STATUS[$state] ?? (string) $state)
                    ->color(fn (?string $state): string => ReturPesanan::WARNA[$state] ?? 'gray'),
                TextColumn::make('pesanan.total')
                    ->label('Total Pesanan')
                    ->money(decimalPlaces: 0),
                TextColumn::make('rekening')
                    ->label('Rekening Refund')
                    ->state(fn (ReturPesanan $record): string => "{$record->nama_bank} {$record->nomor_rekening} a.n. {$record->nama_pemilik_rekening}")
                    ->copyable()
                    ->toggleable(),
                TextColumn::make('jumlah_refund')
                    ->label('Refund')
                    ->placeholder('-')
                    ->money(decimalPlaces: 0),
                TextColumn::make('created_at')
                    ->label('Diajukan')
                    ->dateTime()
                    ->sortable(),
            ])
            ->defaultSort('created_at', 'desc')
            ->filters([
                SelectFilter::make('status')
                    ->label('Filter Status')
                    ->options(ReturPesanan::STATUS),
            ])
            ->recordActions([
                Action::make('setujui')
                    ->label('Setujui')
                    ->icon(Heroicon::OutlinedCheckCircle)
                    ->color('success')
                    ->visible(fn (ReturPesanan $record): bool => $record->status === 'diajukan')
                    ->modalHeading('Setujui Retur')
                    ->modalDescription('Pelanggan akan diminta mengirim barang kembali ke toko.')
                    ->schema([
                        Textarea::make('catatan')
                            ->label('Catatan untuk pelanggan (opsional)')
                            ->placeholder('Mis. alamat pengembalian barang')
                            ->rows(3)
                            ->maxLength(1000),
                    ])
                    ->action(fn (ReturPesanan $record, array $data) => self::jalankan($record, 'disetujui', $data['catatan'] ?? null)),
                Action::make('tolak')
                    ->label('Tolak')
                    ->icon(Heroicon::OutlinedXCircle)
                    ->color('danger')
                    ->visible(fn (ReturPesanan $record): bool => $record->status === 'diajukan')
                    ->modalHeading('Tolak Retur')
                    ->schema([
                        Textarea::make('catatan')
                            ->label('Alasan penolakan')
                            ->required()
                            ->rows(3)
                            ->maxLength(1000),
                    ])
                    ->action(fn (ReturPesanan $record, array $data) => self::jalankan($record, 'ditolak', $data['catatan'])),
                Action::make('terima_barang')
                    ->label('Barang Diterima')
                    ->icon(Heroicon::OutlinedArchiveBoxArrowDown)
                    ->color('primary')
                    ->visible(fn (ReturPesanan $record): bool => $record->status === 'disetujui')
                    ->requiresConfirmation()
                    ->modalHeading('Konfirmasi Barang Retur Diterima')
                    ->modalDescription('Stok seluruh item pesanan akan dikembalikan ke katalog.')
                    ->action(fn (ReturPesanan $record) => self::jalankan($record, 'barang_diterima')),
                Action::make('refund')
                    ->label('Catat Refund')
                    ->icon(Heroicon::OutlinedBanknotes)
                    ->color('success')
                    ->visible(fn (ReturPesanan $record): bool => $record->status === 'barang_diterima')
                    ->modalHeading('Catat Pengembalian Dana')
                    ->modalDescription(fn (ReturPesanan $record): string => "Transfer ke {$record->nama_bank} {$record->nomor_rekening} a.n. {$record->nama_pemilik_rekening}, lalu catat jumlahnya di sini.")
                    ->schema([
                        TextInput::make('jumlah_refund')
                            ->label('Jumlah refund')
                            ->prefix('Rp')
                            ->numeric()
                            ->required()
                            ->minValue(1)
                            ->maxValue(fn (ReturPesanan $record): int => (int) $record->pesanan->total)
                            ->default(fn (ReturPesanan $record): int => (int) $record->pesanan->subtotal),
                        Textarea::make('catatan')
                            ->label('Catatan / nomor referensi transfer')
                            ->rows(2)
                            ->maxLength(1000),
                    ])
                    ->action(fn (ReturPesanan $record, array $data) => self::jalankan(
                        $record,
                        'dana_dikembalikan',
                        $data['catatan'] ?? null,
                        (int) $data['jumlah_refund'],
                    )),
            ]);
    }

    private static function jalankan(ReturPesanan $record, string $tujuan, ?string $catatan = null, ?int $jumlah = null): void
    {
        try {
            $record->pindahStatus($tujuan, $catatan, $jumlah);
        } catch (\DomainException $e) {
            Notification::make()->title('Aksi ditolak')->body($e->getMessage())->danger()->send();

            return;
        }

        Notification::make()
            ->title('Retur diperbarui')
            ->body('Status retur pesanan #' . $record->pesanan->nomor_pesanan . ': ' . ReturPesanan::STATUS[$tujuan] . '.')
            ->success()
            ->send();
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function getPages(): array
    {
        return [
            'index' => ListReturPesanans::route('/'),
        ];
    }
}
