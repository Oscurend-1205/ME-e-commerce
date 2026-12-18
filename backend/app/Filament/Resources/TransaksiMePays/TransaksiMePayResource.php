<?php

namespace App\Filament\Resources\TransaksiMePays;

use App\Filament\Resources\TransaksiMePays\Pages\ListTransaksiMePays;
use App\Models\TransaksiMePay;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

/** Buku besar ME Pay (hanya baca) untuk menelusuri kendala saldo. */
class TransaksiMePayResource extends Resource
{
    protected static ?string $model = TransaksiMePay::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBanknotes;

    protected static string|\UnitEnum|null $navigationGroup = 'Transaksi';

    protected static ?int $navigationSort = 7;

    protected static ?string $modelLabel = 'Transaksi ME Pay';

    protected static ?string $pluralModelLabel = 'Transaksi ME Pay';

    protected static ?string $recordTitleAttribute = 'referensi';

    public static function canCreate(): bool
    {
        return false;
    }

    public static function canEdit(Model $record): bool
    {
        return false;
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime('d M Y H:i')->sortable(),
                TextColumn::make('pelanggan.nama')->label('Pelanggan')->searchable(),
                TextColumn::make('referensi')->label('Referensi')->searchable()->copyable(),
                TextColumn::make('jenis')->label('Jenis')->badge(),
                TextColumn::make('arah')
                    ->label('Arah')
                    ->badge()
                    ->color(fn (string $state) => $state === 'masuk' ? 'success' : 'danger'),
                TextColumn::make('nominal')->label('Nominal')->money('IDR', locale: 'id')->sortable(),
                TextColumn::make('saldo_sesudah')->label('Saldo Sesudah')->money('IDR', locale: 'id'),
                TextColumn::make('status')
                    ->label('Status')
                    ->badge()
                    ->color(fn (string $state) => match ($state) {
                        'berhasil' => 'success',
                        'menunggu' => 'warning',
                        default => 'gray',
                    }),
                TextColumn::make('keterangan')->label('Keterangan')->wrap()->limit(60),
            ])
            ->filters([
                SelectFilter::make('jenis')->options([
                    'topup' => 'Top up',
                    'pembayaran' => 'Pembayaran',
                    'refund' => 'Refund',
                    'penyesuaian' => 'Penyesuaian admin',
                ]),
                SelectFilter::make('status')->options([
                    'menunggu' => 'Menunggu',
                    'berhasil' => 'Berhasil',
                    'gagal' => 'Gagal',
                    'kedaluwarsa' => 'Kedaluwarsa',
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListTransaksiMePays::route('/'),
        ];
    }
}
