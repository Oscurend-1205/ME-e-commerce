<?php

namespace App\Filament\Resources\Pelanggans\RelationManagers;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\CreateAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class AlamatPelangganRelationManager extends RelationManager
{
    protected static string $relationship = 'alamat';

    protected static ?string $title = 'Buku Alamat';

    protected static ?string $modelLabel = 'Alamat';

    public function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('label')
                    ->label('Label')
                    ->placeholder('Rumah / Kantor')
                    ->required()
                    ->maxLength(50),
                TextInput::make('penerima')
                    ->label('Nama Penerima')
                    ->required()
                    ->maxLength(120),
                TextInput::make('no_telp')
                    ->label('No. Telepon')
                    ->tel()
                    ->required()
                    ->maxLength(30),
                Textarea::make('alamat_lengkap')
                    ->label('Alamat Lengkap')
                    ->required()
                    ->columnSpanFull(),
                TextInput::make('kota_id')
                    ->label('ID Kota (RajaOngkir)')
                    ->numeric()
                    ->required(),
                TextInput::make('nama_kota')
                    ->label('Nama Kota')
                    ->required()
                    ->maxLength(120),
                TextInput::make('kode_pos')
                    ->label('Kode Pos')
                    ->maxLength(10),
                Toggle::make('is_utama')
                    ->label('Alamat Utama')
                    ->default(false),
            ]);
    }

    public function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('label')
            ->columns([
                TextColumn::make('label')
                    ->label('Label')
                    ->badge(),
                TextColumn::make('penerima')
                    ->label('Penerima')
                    ->searchable(),
                TextColumn::make('no_telp')
                    ->label('No. Telp'),
                TextColumn::make('nama_kota')
                    ->label('Kota'),
                IconColumn::make('is_utama')
                    ->label('Utama')
                    ->boolean(),
            ])
            ->headerActions([
                CreateAction::make(),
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
}
