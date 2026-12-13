import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/reputation/models/trip_rating.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_screen.dart';
import 'package:praktikum_mobile/core/di/rating_repository_scope.dart';
import 'package:praktikum_mobile/features/reputation/data/local_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_history_screen.dart';
import 'package:praktikum_mobile/routes/ride_results_arguments.dart';
import 'package:praktikum_mobile/features/ride_search/views/ride_results_screen.dart';

import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/views/ajukan_tebengan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/detail_pesanan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/pesanan_saya_screen.dart';
import 'package:praktikum_mobile/features/ride_search/models/ride_filter.dart';
import 'package:praktikum_mobile/features/costs/views/cost_history_screen.dart';
import 'package:praktikum_mobile/features/costs/views/cost_share_screen.dart';
import 'package:praktikum_mobile/features/auth/views/login_screen.dart';
import 'package:praktikum_mobile/features/auth/views/register_screen.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/models/ride_trip.dart';
import 'package:praktikum_mobile/shared/views/not_found_screen.dart';
import 'package:praktikum_mobile/shared/views/passenger_shell_screen.dart';
import 'package:praktikum_mobile/shared/views/ride_detail_screen.dart';

abstract final class AppRoutes {
  static const String login = '/login';
  static const String register = '/daftar';
  static const String home = '/home';
  static const String detail = '/detail';
  static const String rideResults = '/ride-results';
  static const String pesananSaya = '/pesanan-saya';
  static const String ajukanTebengan = '/ajukan-tebengan';
  static const String detailPesanan = '/detail-pesanan';
  static const String costs = '/ongkos';
  static const String costDetail = '/ongkos/rincian';
  static const String profil = '/profil';
  static const String nilaiPengemudi = '/nilai-pengemudi';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case rideResults:
        final args = settings.arguments;
        if (args is! RideResultsArguments) return null;
        return MaterialPageRoute<RideFilter>(
          settings: settings,
          builder: (_) => RideResultsScreen(
            request: args.request,
            repository: args.repository,
            simulateError: args.simulateError,
          ),
        );
      case login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
      case register:
        return MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );
      case home:
        final arguments = settings.arguments;
        if (arguments == null || arguments is String) {
          return MaterialPageRoute<void>(
            builder: (_) =>
                PassengerShellScreen(userName: arguments as String? ?? 'Kamu'),
            settings: settings,
          );
        }
        return null;
      case detail:
        final arguments = settings.arguments;
        final trip = _rideTrip(arguments);
        if (trip == null) return null;
        return MaterialPageRoute<void>(
          builder: (_) => RideDetailScreen(
            ride: trip.ride,
            tripDate: trip.date,
            pickup: trip.pickup,
          ),
          settings: settings,
        );
      case pesananSaya:
        // Argumen opsional: Ride untuk langsung membuka AjukanTebengan.
        final args = settings.arguments;
        return MaterialPageRoute<void>(
          builder: (_) =>
              PesananSayaScreen(initialRide: args is Ride ? args : null),
          settings: settings,
        );
      case ajukanTebengan:
        final arguments = settings.arguments;
        final trip = _rideTrip(arguments);
        if (trip == null) return null;
        // Return type Booking? agar Navigator.pop(context, booking) diterima pemanggil.
        return MaterialPageRoute<Booking>(
          builder: (_) => AjukanTebenganScreen(
            ride: trip.ride,
            initialTripDate: trip.date,
            initialPickup: trip.pickup,
          ),
          settings: settings,
        );
      case detailPesanan:
        final arguments = settings.arguments;
        if (arguments is Booking) {
          return MaterialPageRoute<void>(
            builder: (_) => DetailPesananScreen(booking: arguments),
            settings: settings,
          );
        }
        return null;
      case costs:
        return MaterialPageRoute<void>(
          builder: (_) => const CostHistoryScreen(),
          settings: settings,
        );
      case costDetail:
        final arguments = settings.arguments;
        if (arguments is String) {
          return MaterialPageRoute<void>(
            builder: (_) => CostShareScreen(costShareId: arguments),
            settings: settings,
          );
        }
        return null;
      case nilaiPengemudi:
        final trip = settings.arguments;
        if (trip is! RatingTrip) return null;
        return MaterialPageRoute<TripRating>(
          builder: (context) => RatingScreen(
            trip: trip,
            userId: trip.passengerId,
            repository:
                RatingRepositoryScope.maybeOf(context) ??
                LocalRatingRepository(LocalRatingStorage()),
          ),
          settings: settings,
        );
      case profil:
        return MaterialPageRoute<void>(
          builder: (context) => RatingHistoryScreen(
            repository:
                RatingRepositoryScope.maybeOf(context) ??
                LocalRatingRepository(LocalRatingStorage()),
          ),
          settings: settings,
        );
      default:
        return null;
    }
  }

  /// Info/Ajukan Tebengan menerima [RideTrip] atau [Ride] tanpa tanggal.
  static RideTrip? _rideTrip(Object? arguments) => switch (arguments) {
    final RideTrip trip => trip,
    final Ride ride => RideTrip(ride: ride),
    _ => null,
  };

  /// `Never` cocok dengan `Route<T?>` apa pun, sehingga 404 tetap tampil saat
  /// pemanggil memakai `pushNamed<T>` bertipe. Hasil baliknya selalu `null`.
  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<Never>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }
}
