import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/ajukan_tebengan_view_model.dart';
import 'package:praktikum_mobile/features/booking/views/ajukan_tebengan_screen.dart';
import 'package:praktikum_mobile/features/ride_search/data/fixtures/demo_rides.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/maps/viewmodels/location_picker_view_model.dart';
import 'package:praktikum_mobile/shared/maps/widgets/open_street_map_view.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

/// Titik jemput harus dekat jalur tebengan (maks. 500 m), bukan di mana saja.
void main() {
  final ride = demoRides.first;
  final route = ride.geography!.route;
  final start = route.points.first;
  final middle = route.points[route.points.length ~/ 2];

  /// Titik [meters] di utara [from].
  GeoPoint north(GeoPoint from, double meters) =>
      GeoPoint(from.latitude + meters / 111195, from.longitude);
  MapLocation place(GeoPoint point) =>
      MapLocation(label: 'Halte', address: 'Halte Tes', point: point);
  const paris = GeoPoint(48.8566, 2.3522);

  test('Jarak dihitung ke bagian jalur terdekat, bukan hanya ujungnya', () {
    expect(route.distanceTo(middle), lessThan(1));
    expect(route.isNear(middle), isTrue);
    expect(route.isNear(paris), isFalse);
    expect(route.distanceTo(paris), greaterThan(10000000));
  });

  test('Pemilih pin menolak titik yang jauh dan menyebut jaraknya', () async {
    final viewModel = LocationPickerViewModel(
      service: FakeMapService(),
      route: route,
    );
    addTearDown(viewModel.dispose);
    viewModel.selectPlace(place(paris));
    expect(viewModel.canConfirm, isFalse);
    expect(viewModel.confirm(), isNull);
    expect(viewModel.distanceError, contains('Terlalu jauh dari jalur'));
    expect(viewModel.distanceError, contains('maksimal 500 m'));

    viewModel.selectPlace(place(middle));
    expect(viewModel.distanceError, isNull);
    expect(viewModel.confirm()?.label, 'Halte');

    // Pemilih Dari/Ke di Cari tidak punya jalur, jadi tetap bebas.
    final free = LocationPickerViewModel(service: FakeMapService());
    addTearDown(free.dispose);
    free.selectPlace(place(paris));
    expect(free.canConfirm, isTrue);
  });

  test('Jarak ditulis mudah dibaca', () {
    expect(formatDistance(346), '350 m');
    expect(formatDistance(3240), '3,2 km');
    expect(formatDistance(12480000), '12.480 km');
  });

  AjukanTebenganViewModel form(MapLocation? pickup) {
    final repository = LocalBookingRepository(
      initialBookings: [],
      delay: Duration.zero,
    );
    addTearDown(repository.dispose);
    final viewModel = AjukanTebenganViewModel(
      ride: ride,
      repository: repository,
      initialPickup: pickup,
    );
    addTearDown(viewModel.dispose);
    return viewModel;
  }

  test('"Dari" yang dicari jadi titik jemput hanya bila dekat jalur', () async {
    expect(form(place(north(start, 200))).hasPickupPin, isTrue);
    expect(form(place(paris)).hasPickupPin, isFalse);

    // Mengetik saja tidak cukup: letaknya tidak bisa dicek.
    final typed = form(null);
    expect(
      typed.validatePickup('Depan halte'),
      'Tandai titiknya di peta dulu, ya',
    );
    expect(await typed.submitBooking(pickup: 'Depan halte'), isNull);
    typed.setPickupPin(place(middle));
    expect(typed.validatePickup('Depan halte'), isNull);
    expect(await typed.submitBooking(pickup: 'Depan halte'), isNotNull);
  });

  testWidgets('Form: peta menampilkan jalur dan mengunci pin yang jauh', (
    tester,
  ) async {
    final repository = LocalBookingRepository(delay: Duration.zero);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      MaterialApp(
        theme: AppTheme.light,
        home: AjukanTebenganScreen(ride: ride, repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peta'));
    await tester.pumpAndSettle();

    final map = tester.widget<OpenStreetMapView>(
      find.byType(OpenStreetMapView),
    );
    expect(map.geography, ride.geography);
    expect(map.corridorMeters, routeCorridorMeters);

    FilledButton confirm() =>
        tester.widget(find.widgetWithText(FilledButton, 'Gunakan Pin Ini'));
    map.onTap!(paris);
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terlalu jauh dari jalur'), findsOneWidget);
    expect(confirm().onPressed, isNull);

    map.onTap!(middle);
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terlalu jauh dari jalur'), findsNothing);
    expect(confirm().onPressed, isNotNull);
    await tester.tap(find.text('Gunakan Pin Ini'));
    await tester.pumpAndSettle();
    expect(find.text('Pin peta tersimpan'), findsOneWidget);
  });
}
