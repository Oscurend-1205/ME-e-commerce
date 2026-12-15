<?php

namespace App\Filament\Resources\Percakapans;

use App\Filament\Resources\Percakapans\Pages\EditPercakapan;
use App\Filament\Resources\Percakapans\Pages\ListPercakapans;
use App\Filament\Resources\Percakapans\RelationManagers\PesanChatRelationManager;
use App\Models\Percakapan;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class PercakapanResource extends Resource
{
    protected static ?string $model = Percakapan::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedChatBubbleLeftRight;

    protected static string|\UnitEnum|null $navigationGroup = 'Master Data';

    protected static ?int $navigationSort = 11;

    protected static ?string $modelLabel = 'Percakapan';

    protected static ?string $pluralModelLabel = 'Percakapan';

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                Select::make('tipe')
                    ->label('Tipe')
                    ->options([
                        'pribadi' => 'Pribadi',
                        'grup' => 'Grup',
                    ])
                    ->disabled(),
                TextInput::make('nama')
                    ->label('Nama Grup')
                    ->maxLength(120),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('id')
                    ->label('ID')
                    ->sortable(),
                TextColumn::make('tipe')
                    ->label('Tipe')
                    ->badge()
                    ->color(fn (string $state): string => $state === 'grup' ? 'info' : 'gray'),
                TextColumn::make('nama')
                    ->label('Nama Grup')
                    ->placeholder('(Obrolan Pribadi)')
                    ->searchable(),
                TextColumn::make('anggota_count')
                    ->label('Anggota')
                    ->counts('anggota'),
                TextColumn::make('pesan_count')
                    ->label('Pesan')
                    ->counts('pesan'),
                TextColumn::make('updated_at')
                    ->label('Aktivitas Terakhir')
                    ->dateTime('d M Y H:i')
                    ->sortable(),
            ])
            ->defaultSort('updated_at', 'desc')
            ->filters([
                SelectFilter::make('tipe')
                    ->options([
                        'pribadi' => 'Pribadi',
                        'grup' => 'Grup',
                    ]),
            ])
            ->recordActions([
                EditAction::make()->label('Lihat / Moderasi'),
                DeleteAction::make(),
            ]);
    }

    public static function getRelations(): array
    {
        return [
            PesanChatRelationManager::class,
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPercakapans::route('/'),
            'edit' => EditPercakapan::route('/{record}/edit'),
        ];
    }
}
