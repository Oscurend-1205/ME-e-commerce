<?php

namespace App\Filament\Resources\Percakapans\RelationManagers;

use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class PesanChatRelationManager extends RelationManager
{
    protected static string $relationship = 'pesan';

    protected static ?string $title = 'Riwayat Pesan';

    protected static ?string $modelLabel = 'Pesan';

    public function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('pengirim.nama')
                    ->label('Pengirim')
                    ->searchable(),
                TextColumn::make('isi')
                    ->label('Isi Pesan')
                    ->wrap()
                    ->searchable(),
                TextColumn::make('created_at')
                    ->label('Waktu')
                    ->dateTime('d M Y H:i')
                    ->sortable(),
            ])
            ->defaultSort('id', 'desc')
            ->recordActions([
                DeleteAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
