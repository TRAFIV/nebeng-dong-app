<?php

namespace App\Providers\Filament;

use App\Filament\Pages\Auth\Login;
use App\Filament\Pages\Dashboard;
use Filament\FontProviders\LocalFontProvider;
use Filament\Http\Middleware\Authenticate;
use Filament\Http\Middleware\AuthenticateSession;
use Filament\Http\Middleware\DisableBladeIconComponents;
use Filament\Http\Middleware\DispatchServingFilamentEvent;
use Filament\Navigation\NavigationGroup;
use Filament\Panel;
use Filament\PanelProvider;
use Filament\Support\Colors\Color;
use Filament\View\PanelsRenderHook;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Routing\Middleware\SubstituteBindings;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\HtmlString;
use Illuminate\View\Middleware\ShareErrorsFromSession;

class AdminPanelProvider extends PanelProvider
{
    public function panel(Panel $panel): Panel
    {
        return $panel
            ->default()
            ->id('admin')
            ->path('admin')
            ->login(Login::class)
            ->brandName('Nebeng Dong Admin')
            ->brandLogo(fn () => view('filament.admin.brand'))
            ->brandLogoHeight('2rem')
            ->favicon(asset('nebeng-admin/favicon.svg'))
            ->font(
                'Plus Jakarta Sans',
                url: asset('nebeng-admin/fonts.css'),
                provider: LocalFontProvider::class,
            )
            ->colors([
                'primary' => self::brandPalette(),
            ])
            // Tema terang saja, sama dengan aplikasi.
            ->darkMode(false)
            ->globalSearch(false)
            ->sidebarCollapsibleOnDesktop()
            ->navigationGroups([
                NavigationGroup::make('Perjalanan'),
                NavigationGroup::make('Keuangan'),
            ])
            ->discoverResources(in: app_path('Filament/Resources'), for: 'App\Filament\Resources')
            ->discoverPages(in: app_path('Filament/Pages'), for: 'App\Filament\Pages')
            ->pages([
                Dashboard::class,
            ])
            ->discoverWidgets(in: app_path('Filament/Widgets'), for: 'App\Filament\Widgets')
            ->renderHook(
                PanelsRenderHook::STYLES_AFTER,
                fn () => new HtmlString(
                    '<link rel="stylesheet" href="'.asset('nebeng-admin/leaflet/leaflet.css').'">'
                    .'<link rel="stylesheet" href="'.asset('nebeng-admin/admin.css').'">'
                ),
            )
            // Leaflet dimuat sebelum Alpine agar peta di form langsung bisa dibuat.
            ->renderHook(
                PanelsRenderHook::HEAD_END,
                fn () => new HtmlString(
                    '<script src="'.asset('nebeng-admin/leaflet/leaflet.js').'"></script>'
                    .'<script src="'.asset('nebeng-admin/admin.js').'"></script>'
                ),
            )
            ->renderHook(
                PanelsRenderHook::AUTH_LOGIN_FORM_BEFORE,
                fn () => view('filament.admin.login-hero'),
            )
            ->middleware([
                EncryptCookies::class,
                AddQueuedCookiesToResponse::class,
                StartSession::class,
                AuthenticateSession::class,
                ShareErrorsFromSession::class,
                PreventRequestForgery::class,
                SubstituteBindings::class,
                DisableBladeIconComponents::class,
                DispatchServingFilamentEvent::class,
            ])
            ->authMiddleware([
                Authenticate::class,
            ]);
    }

    /**
     * Oranye logo (#E9461D) sebagai 500. Tombol memakai 600 yang sedikit lebih
     * gelap (#C73A13) supaya teks putih terbaca (kontras 5,2:1, WCAG AA).
     *
     * @return array<int, string>
     */
    public static function brandPalette(): array
    {
        // array_replace, bukan spread: spread menomori ulang kunci 50, 100, ….
        return array_replace(Color::hex('#E9461D'), [
            500 => Color::convertToOklch('#E9461D'),
            600 => Color::convertToOklch('#C73A13'),
            700 => Color::convertToOklch('#A62F10'),
            800 => Color::convertToOklch('#85260E'),
            900 => Color::convertToOklch('#6B200D'),
        ]);
    }
}
