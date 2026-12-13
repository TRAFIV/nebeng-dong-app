import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/auth/views/login_screen.dart';
import 'package:praktikum_mobile/features/auth/views/register_screen.dart';
import 'package:praktikum_mobile/features/booking/data/fixtures/demo_bookings.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/views/ajukan_tebengan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/detail_pesanan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/pesanan_saya_screen.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/views/cost_history_screen.dart';
import 'package:praktikum_mobile/features/costs/views/cost_share_screen.dart';
import 'package:praktikum_mobile/features/reputation/data/local_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/data/sample_rating_trips.dart';
import 'package:praktikum_mobile/features/reputation/views/profile_screen.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_history_screen.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_screen.dart';
import 'package:praktikum_mobile/features/ride_search/data/fixtures/demo_rides.dart';
import 'package:praktikum_mobile/features/ride_search/data/local_ride_repository.dart';
import 'package:praktikum_mobile/features/ride_search/models/ride_search_request.dart';
import 'package:praktikum_mobile/features/ride_search/views/departure_time_sheet.dart';
import 'package:praktikum_mobile/features/ride_search/views/home_screen.dart';
import 'package:praktikum_mobile/features/ride_search/views/ride_results_screen.dart';
import 'package:praktikum_mobile/shared/views/ride_detail_screen.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../support/app_fonts.dart';
import '../support/map_test_support.dart';

/// Setiap layar penumpang: tombol minimal 48×48, semua yang bisa diketuk punya
/// label, kontras teks WCAG AA, dan tidak ada yang meluber saat teks HP
/// diperbesar. Layar baru cukup ditambahkan ke daftar di bawah.
///
/// Screenshot: --dart-define=SAVE_SCREENSHOTS=true (build/ux-audit/).
void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('Semua layar mudah dibaca dan disentuh, teks ${scale}x', (
      tester,
    ) async {
      await loadAppFonts();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final rides = LocalRideRepository(delay: Duration.zero);
      final bookings = LocalBookingRepository(delay: Duration.zero);
      final costs = LocalCostRepository(delay: Duration.zero);
      await tester.runAsync(costs.fetchCostShares);
      final ratings = LocalRatingRepository(
        LocalRatingStorage(),
        delay: Duration.zero,
      );
      final finished = demoBookings.first.copyWith(
        tripStatus: BookingTripStatus.completed,
        costShareId: '1',
        tripId: '2',
      );
      // Jam tes 07.12: yang cabut 07.05 sedang di jalan.
      final ride = demoRides.first;
      final middle = ride
          .geography!
          .route
          .points[ride.geography!.route.points.length ~/ 2];
      Booking accepted(String departure) => demoBookings.first.copyWith(
        ride: ride,
        tripDate: DateTime(2026, 11, 24),
        departureTime: departure,
        pickupLat: middle.latitude,
        pickupLng: middle.longitude,
      );
      Widget detail(Booking booking) => DetailPesananScreen(
        booking: booking,
        repository: LocalBookingRepository(
          initialBookings: [booking],
          delay: Duration.zero,
        ),
      );

      final screens = <String, Widget>{
        '01-masuk': const LoginScreen(),
        '01b-daftar': const RegisterScreen(),
        '02-cari': HomeScreen(
          userName: 'Mikail',
          repository: rides,
          initialOrigin: khatibPlace,
          initialDestination: unandPlace,
        ),
        '03-jam': const Scaffold(body: DepartureTimeSheet(selected: 450)),
        '04-hasil': RideResultsScreen(
          request: const RideSearchRequest(
            origin: khatibPlace,
            destination: unandPlace,
          ),
          repository: rides,
        ),
        '05-info': RideDetailScreen(
          ride: demoRides.first,
          tripDate: DateTime(2026, 11, 24),
        ),
        '06-ajukan': AjukanTebenganScreen(
          ride: demoRides.first,
          repository: bookings,
        ),
        '07-pesanan': PesananSayaScreen(repository: bookings),
        '08-detail': detail(demoBookings[1]),
        '08b-detail-sebelum': detail(accepted('07.30')),
        '08c-detail-jalan': detail(accepted('07.05')),
        '09-detail-selesai': detail(finished),
        '10-detail-dinilai': detail(finished.copyWith(ratingScore: 4)),
        '11-ongkos': CostHistoryScreen(repository: costs),
        '12-rincian': CostShareScreen(
          costShareId: costs.costShares.first.id,
          repository: costs,
        ),
        '13-profil': Scaffold(
          body: ProfileScreen(ratingRepository: ratings, onLogout: () async {}),
        ),
        '14-penilaian': RatingHistoryScreen(repository: ratings),
        '15-nilai': RatingScreen(
          trip: sampleRatingTrips.first,
          userId: ratingDemoUserId,
          repository: ratings,
        ),
      };

      final semantics = tester.ensureSemantics();
      for (final MapEntry(key: name, value: screen) in screens.entries) {
        final boundary = GlobalKey();
        await pumpTestWidget(
          tester,
          RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              key: ValueKey(name),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              locale: const Locale('id'),
              supportedLocales: const [Locale('id')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (const bool.fromEnvironment('SAVE_SCREENSHOTS')) {
          await _capture(tester, boundary, '$name-$scale');
        }

        expect(tester.takeException(), isNull, reason: '$name meluber');

        // Layar tinggi: bagian yang biasanya perlu digulir ikut diperiksa dan
        // tidak ada teks yang setengah tertutup bar bawah.
        tester.view.physicalSize = const Size(360, 2400);
        await tester.pumpAndSettle();
        for (final guideline in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final result = await guideline.evaluate(tester);
          expect(result.passed, isTrue, reason: '$name: ${result.reason}');
        }
        tester.view.physicalSize = const Size(360, 800);
      }
      semantics.dispose();
    });
  }
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build/ux-audit').create(recursive: true);
    await File('build/ux-audit/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
