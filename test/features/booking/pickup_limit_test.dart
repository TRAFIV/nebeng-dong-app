import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/ajukan_tebengan_view_model.dart';
import 'package:praktikum_mobile/features/booking/views/ajukan_tebengan_screen.dart';
import 'package:praktikum_mobile/features/ride_search/data/fixtures/demo_rides.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/maps/viewmodels/location_picker_view_model.dart';
import 'package:praktikum_mobile/shared/utils/distance_format.dart';
import 'package:praktikum_mobile/shared/maps/widgets/open_street_map_view.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

/// Titik jemput selalu di jalan yang dilewati tebengan, bukan di mana saja.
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
    expect(route.distanceTo(paris), greaterThan(10000000));
  });

  test('Pin selalu menempel di jalur, dari ketukan maupun pencarian', () async {
    final viewModel = LocationPickerViewModel(
      service: FakeMapService(),
      route: route,
    );
    addTearDown(viewModel.dispose);
    for (final target in [paris, north(middle, 250), north(start, 5)]) {
      viewModel.placePin(target);
      expect(route.distanceTo(viewModel.selected!.point), lessThan(1));
    }
    // Geseran kecil tidak perlu dijelaskan, yang jauh disebut jaraknya.
    expect(viewModel.snapNote, isNull);
    viewModel.placePin(north(start, 320));
    expect(viewModel.snapNote, contains('Pin dipindah ke jalur tebengan, ± '));

    // Tempat di tepi jalan: nama dan alamatnya tetap dipakai.
    viewModel.selectPlace(place(north(middle, 15)));
    expect(viewModel.confirm()?.label, 'Halte');
    expect(route.distanceTo(viewModel.confirm()!.point), lessThan(1));

    // Tempat yang jauh: alamat titik jemputnya dicari sendiri.
    viewModel.selectPlace(place(paris));
    expect(viewModel.address, isEmpty);
    expect(viewModel.resolving, isTrue);
    expect(route.distanceTo(viewModel.selected!.point), lessThan(1));

    // Pemilih Dari/Ke di Cari tidak punya jalur, jadi tetap bebas.
    final free = LocationPickerViewModel(service: FakeMapService());
    addTearDown(free.dispose);
    free.selectPlace(place(paris));
    expect(free.selected!.point, paris);
    expect(free.snapNote, isNull);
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

  test('"Dari" yang dicari jadi titik jemput bila di tepi jalur', () async {
    final roadside = form(place(north(start, 30)));
    expect(roadside.pickupPin?.label, 'Halte');
    expect(route.distanceTo(roadside.pickupPin!.point), lessThan(1));
    expect(form(place(north(start, 320))).hasPickupPin, isFalse);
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

  test('Yang agak jauh diarahkan ke titik jalur terdekat', () {
    final home = place(north(start, 320));
    final viewModel = form(home);
    expect(viewModel.hasPickupPin, isFalse);
    expect(viewModel.pickupHint, contains('dari jalur. Ketuk Peta'));
    final suggestion = viewModel.suggestedPickup!.point;
    expect(route.distanceTo(suggestion), lessThan(1));
    expect(
      home.point.distanceTo(suggestion),
      closeTo(route.distanceTo(home.point), 2),
    );
    // Tanpa lokasi penumpang, mulai dari asal tebengan.
    expect(form(null).suggestedPickup, ride.geography!.origin);
    expect(
      form(null).pickupHint,
      'Titik jemput ada di jalan yang dilewati ${ride.driverName}.',
    );
  });

  testWidgets('Form: di mana pun peta diketuk, titik jemputnya di jalur', (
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

    map.onTap!(north(middle, 400));
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pin dipindah ke jalur'), findsOneWidget);
    final moved = tester.widget<OpenStreetMapView>(
      find.byType(OpenStreetMapView),
    );
    expect(route.distanceTo(moved.selected!), lessThan(1));
    // Peta ikut ke pin, meski jalurnya tadi di luar layar.
    expect(
      moved.controller!.camera.visibleBounds.contains(
        mapLatLng(moved.selected!),
      ),
      isTrue,
    );
    await tester.tap(find.text('Gunakan Pin Ini'));
    await tester.pumpAndSettle();
    expect(find.text('Pin peta tersimpan'), findsOneWidget);
  });

  testWidgets('Peta menandai "Tempatmu" dan jaraknya ikut pin', (tester) async {
    final home = place(north(middle, 320));
    final repository = LocalBookingRepository(delay: Duration.zero);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      MaterialApp(
        theme: AppTheme.light,
        home: AjukanTebenganScreen(
          ride: ride,
          repository: repository,
          initialPickup: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peta'));
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();

    OpenStreetMapView map() => tester.widget(find.byType(OpenStreetMapView));
    String note() =>
        '± ${formatDistance(home.point.distanceTo(map().selected!))}';
    expect(map().walkFrom, home.point);
    expect(find.bySemanticsLabel('Tempatmu'), findsOneWidget);
    final nearest = note();
    expect(find.text(nearest), findsOneWidget);
    expect(find.textContaining('$nearest dari tempatmu'), findsOneWidget);

    map().onTap!(start);
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(note(), isNot(nearest));
    expect(find.textContaining('${note()} dari tempatmu'), findsOneWidget);
  });
}
