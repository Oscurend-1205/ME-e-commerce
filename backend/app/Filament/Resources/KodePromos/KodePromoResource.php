<?php

namespace App\Filament\Resources\KodePromos;

use App\Filament\Resources\KodePromos\Pages\CreateKodePromo;
use App\Filament\Resources\KodePromos\Pages\EditKodePromo;
use App\Filament\Resources\KodePromos\Pages\ListKodePromos;
use App\Models\KodePromo;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class KodePromoResource extends Resource
{
    protected static ?string $model = KodePromo::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedTicket;

    protected static string|\UnitEnum|null $navigationGroup = 'Master Data';

    protected static ?int $navigationSort = 6;

    protected static ?string $modelLabel = 'Kode Promo';

    protected static ?string $pluralModelLabel = 'Kode Promo';

    protected static ?string $recordTitleAttribute = 'kode';

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('kode')
                    ->label('Kode')
                    ->required()
                    ->maxLength(40)
                    ->unique(ignoreRecord: true)
                    ->helperText('Otomatis menjadi huruf besar. Contoh: ASIKINAJA'),
                TextInput::make('deskripsi')
                    ->label('Deskripsi')
                    ->maxLength(255),
                Select::make('jenis')
                    ->label('Jenis Potongan')
                    ->options([
                        'persen' => 'Persen (%) dari harga produk',
                        'nominal' => 'Nominal (Rp)',
                    ])
                    ->default('persen')
                    ->required()
                    ->live(),
                TextInput::make('nilai')
                    ->label('Nilai Potongan')
                    ->required()
                    ->numeric()
                    ->minValue(1)
                    ->maxValue(fn ($get) => $get('jenis') === 'persen' ? 100 : 100000000)
                    ->helperText('Persen: 1-100. Nominal: jumlah rupiah.'),
                TextInput::make('maks_diskon')
                    ->label('Maksimal Potongan (Rp)')
                    ->numeric()
                    ->minValue(1)
                    ->prefix('Rp')
                    ->helperText('Kosongkan bila tanpa batas.'),
                TextInput::make('min_belanja')
                    ->label('Minimal Belanja (Rp)')
                    ->numeric()
                    ->minValue(0)
                    ->default(0)
                    ->prefix('Rp'),
                TextInput::make('kuota')
                    ->label('Kuota Pemakaian')
                    ->numeric()
                    ->minValue(1)
                    ->helperText('Kosongkan bila tanpa batas.'),
                DateTimePicker::make('mulai_pada')->label('Mulai Berlaku'),
                DateTimePicker::make('berakhir_pada')->label('Berakhir Pada'),
                Toggle::make('aktif')->label('Aktif')->default(true),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('kode')
            ->columns([
                TextColumn::make('kode')->label('Kode')->searchable()->sortable(),
                TextColumn::make('jenis')->label('Jenis')->badge(),
                TextColumn::make('nilai')->label('Nilai')->sortable(),
                TextColumn::make('terpakai')->label('Terpakai')->sortable(),
                TextColumn::make('kuota')->label('Kuota')->placeholder('Tanpa batas'),
                IconColumn::make('aktif')->label('Aktif')->boolean(),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListKodePromos::route('/'),
            'create' => CreateKodePromo::route('/create'),
            'edit' => EditKodePromo::route('/{record}/edit'),
        ];
    }
}
