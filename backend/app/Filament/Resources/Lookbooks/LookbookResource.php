<?php

namespace App\Filament\Resources\Lookbooks;

use App\Support\Media;
use App\Filament\Resources\Lookbooks\Pages\CreateLookbook;
use App\Filament\Resources\Lookbooks\Pages\EditLookbook;
use App\Filament\Resources\Lookbooks\Pages\ListLookbooks;
use App\Models\Lookbook;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class LookbookResource extends Resource
{
    protected static ?string $model = Lookbook::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBookOpen;

    protected static string|\UnitEnum|null $navigationGroup = 'Tampilan';

    protected static ?int $navigationSort = 10;

    protected static ?string $modelLabel = 'Lookbook Majalah';

    protected static ?string $pluralModelLabel = 'Lookbook Majalah';

    protected static ?string $recordTitleAttribute = 'judul';

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('edisi')
                    ->label('Edisi')
                    ->default('EDISI 01 // 2026')
                    ->required()
                    ->maxLength(80),
                TextInput::make('judul')
                    ->label('Judul Utama')
                    ->required()
                    ->maxLength(180),
                TextInput::make('subjudul')
                    ->label('Subjudul')
                    ->maxLength(255)
                    ->columnSpanFull(),
                TextInput::make('kutipan')
                    ->label('Kutipan Majalah (Pull Quote)')
                    ->maxLength(500)
                    ->columnSpanFull(),
                Textarea::make('cerita')
                    ->label('Artikel / Cerita Majalah')
                    ->rows(5)
                    ->columnSpanFull(),
                FileUpload::make('gambar_utama')
                    ->label('Foto Sampul Utama')
                    ->image()
                    ->disk(Media::disk())
                    ->fetchFileInformation(false)
                    ->directory('produk')
                    ->visibility('public'),
                FileUpload::make('galeri')
                    ->label('Galeri Foto Majalah (Bisa Banyak)')
                    ->image()
                    ->multiple()
                    ->reorderable()
                    ->disk(Media::disk())
                    ->fetchFileInformation(false)
                    ->directory('produk')
                    ->visibility('public'),
                TextInput::make('urutan')
                    ->label('Urutan Tampil')
                    ->numeric()
                    ->default(1)
                    ->required(),
                Toggle::make('aktif')
                    ->label('Aktif')
                    ->default(true),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                ImageColumn::make('gambar_utama')
                    ->label('Sampul')
                    ->disk(Media::disk())
                    ->fetchFileInformation(false)
                    ->square(),
                TextColumn::make('edisi')
                    ->label('Edisi')
                    ->badge()
                    ->searchable(),
                TextColumn::make('judul')
                    ->label('Judul')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('urutan')
                    ->label('Urutan')
                    ->sortable(),
                IconColumn::make('aktif')
                    ->label('Aktif')
                    ->boolean(),
            ])
            ->defaultSort('urutan', 'asc')
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListLookbooks::route('/'),
            'create' => CreateLookbook::route('/create'),
            'edit' => EditLookbook::route('/{record}/edit'),
        ];
    }
}
