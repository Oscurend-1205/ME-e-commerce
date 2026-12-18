<?php

namespace App\Filament\Resources\DompetMePays;

use App\Exceptions\MePayException;
use App\Filament\Resources\DompetMePays\Pages\ListDompetMePays;
use App\Models\DompetMePay;
use App\Services\MePayService;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Model;

class DompetMePayResource extends Resource
{
    protected static ?string $model = DompetMePay::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedWallet;

    protected static string|\UnitEnum|null $navigationGroup = 'Transaksi';

    protected static ?int $navigationSort = 6;

    protected static ?string $modelLabel = 'Dompet ME Pay';

    protected static ?string $pluralModelLabel = 'Dompet ME Pay';

    protected static ?string $recordTitleAttribute = 'id';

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
            ->defaultSort('updated_at', 'desc')
            ->columns([
                TextColumn::make('pelanggan.nama')->label('Pelanggan')->searchable()->weight('bold'),
                TextColumn::make('pelanggan.email')->label('Email')->searchable(),
                TextColumn::make('saldo')->label('Saldo')->money('IDR', locale: 'id')->sortable(),
                TextColumn::make('updated_at')->label('Terakhir Berubah')->dateTime('d M Y H:i')->sortable(),
            ])
            ->recordActions([
                Action::make('atur_saldo')
                    ->label('Atur Saldo')
                    ->icon(Heroicon::OutlinedAdjustmentsHorizontal)
                    ->color('warning')
                    ->modalHeading(fn (DompetMePay $record) => 'Atur saldo '.($record->pelanggan?->nama ?? 'pelanggan'))
                    ->modalDescription(fn (DompetMePay $record) => 'Saldo saat ini Rp '.number_format($record->saldo, 0, ',', '.').'. Setiap penyesuaian tercatat di riwayat pelanggan beserta alasannya.')
                    ->schema([
                        Select::make('arah')
                            ->label('Tindakan')
                            ->options(['masuk' => 'Tambah saldo', 'keluar' => 'Kurangi saldo'])
                            ->default('masuk')
                            ->required(),
                        TextInput::make('nominal')
                            ->label('Nominal')
                            ->numeric()
                            ->minValue(1)
                            ->maxValue(MePayService::MAKS_SALDO)
                            ->prefix('Rp')
                            ->required(),
                        Textarea::make('alasan')
                            ->label('Alasan (tercatat di audit)')
                            ->required()
                            ->maxLength(300)
                            ->rows(3),
                    ])
                    ->action(function (DompetMePay $record, array $data): void {
                        $admin = auth()->user();
                        try {
                            $trx = app(MePayService::class)->aturSaldoAdmin(
                                $record->pelanggan,
                                $data['arah'],
                                (int) $data['nominal'],
                                $data['alasan'],
                                $admin?->id,
                                $admin?->name,
                            );
                        } catch (MePayException $e) {
                            Notification::make()->title($e->getMessage())->danger()->send();

                            return;
                        }

                        Notification::make()
                            ->title('Saldo diperbarui')
                            ->body('Saldo baru: Rp '.number_format((int) $trx->saldo_sesudah, 0, ',', '.'))
                            ->success()
                            ->send();
                    }),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListDompetMePays::route('/'),
        ];
    }
}
