<?php

namespace App\Filament\Pages;

use App\Filament\Widgets\ActionQueueWidget;
use App\Filament\Widgets\OverviewStatsWidget;
use Filament\Pages\Dashboard as BaseDashboard;
use Filament\Support\Icons\Heroicon;
use Illuminate\Contracts\Support\Htmlable;

/** Beranda admin: yang perlu ditindak dulu, angka ringkasan di bawahnya. */
class Dashboard extends BaseDashboard
{
    protected static ?string $title = 'Beranda';

    protected static string|\BackedEnum|null $navigationIcon = Heroicon::OutlinedHome;

    public function getHeading(): string|Htmlable|null
    {
        $name = strtok((string) auth()->user()?->name, ' ') ?: 'Admin';

        return "Halo, {$name} 👋";
    }

    public function getSubheading(): string|Htmlable|null
    {
        return 'Ini yang perlu kamu urus hari ini.';
    }

    public function getWidgets(): array
    {
        return [
            ActionQueueWidget::class,
            OverviewStatsWidget::class,
        ];
    }

    public function getColumns(): int|array
    {
        return 1;
    }
}
