<?php

namespace App\Filament\Resources\Drivers\Pages;

use App\Filament\Resources\Drivers\DriverResource;
use App\Models\Driver;
use App\Models\Trip;
use Filament\Actions\DeleteAction;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\EditRecord;

class EditDriver extends EditRecord
{
    protected static string $resource = DriverResource::class;

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make()
                ->before(function (Driver $record, DeleteAction $action): void {
                    if (Trip::where('driver_id', $record->id)->exists()) {
                        Notification::make()
                            ->title('Pengemudi ini sudah punya perjalanan')
                            ->body('Riwayat penumpang masih membutuhkannya. Sembunyikan rutenya dari menu Rute.')
                            ->warning()
                            ->send();
                        $action->cancel();
                    }
                }),
        ];
    }
}
