<?php

namespace App\Filament\Resources\Percakapans\Pages;

use App\Filament\Resources\Percakapans\PercakapanResource;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditPercakapan extends EditRecord
{
    protected static string $resource = PercakapanResource::class;

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make(),
        ];
    }
}
