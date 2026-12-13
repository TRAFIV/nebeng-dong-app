import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/booking/data/booking_json.dart';
import 'package:praktikum_mobile/features/booking/data/remote_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/utils/trip_estimate.dart';
import 'package:praktikum_mobile/features/booking/views/detail_pesanan_screen.dart';
import 'package:praktikum_mobile/features/booking/widgets/trip_progress_card.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/maps/widgets/open_street_map_view.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';
import 'action_states_test.dart' show accepted, bookingJson, finished;

/// Jalur lurus ke timur, 20 menit; titik jemput tepat di tengahnya.
const routeJson = {
  'distance_m': 10000,
  'duration_s': 1200,
  'coordinates': [
    [100.0, 0.0],
    [100.05, 0.0],
    [100.1, 0.0],
  ],
};
const atMiddle = {'pickup_lat': 0.001, 'pickup_lng': 100.05};

void at(int hour, int minute, [int second = 0]) =>
    AppClock.now = () => DateTime(2026, 11, 24, hour, minute, second);

void main() {
  final original = AppClock.now;
  tearDown(() => AppClock.now = original);

  test('Posisi dan tahap mengikuti jam cabut dan lama tempuh', () {
    final estimate = TripEstimate(
      route: bookingRouteFromJson({'route': routeJson})!,
      departure: DateTime(2026, 11, 24, 7, 30),
      pickup: const GeoPoint(0.001, 100.05),
    );
    DateTime time(int minute) => DateTime(2026, 11, 24, 7, minute);

    expect(estimate.pickupFraction, closeTo(0.5, 0.001));
    expect(estimate.pickupTime, time(40));
    expect(estimate.arrival, time(50));
    expect(estimate.phaseAt(time(29)), TripPhase.beforeDeparture);
    expect(estimate.phaseAt(time(35)), TripPhase.toPickup);
    expect(estimate.phaseAt(time(40)), TripPhase.toDestination);
    expect(estimate.phaseAt(time(50)), TripPhase.arrived);
    expect(estimate.positionAt(time(35)).longitude, closeTo(100.025, 0.0001));
    expect(estimate.positionAt(time(20)).longitude, 100.0);
    expect(estimate.positionAt(time(59)).longitude, closeTo(100.1, 0.0001));
  });

  Future<void> openDetail(
    WidgetTester tester,
    Map<String, Object?> booking, {
    bool withRoute = true,
  }) async {
    final json = bookingJson(booking);
    final api = ApiClient(
      baseUrl: Uri.parse('https://server.test/api/v1'),
      tokenStore: MemoryTokenStore('token'),
      client: MockClient((request) async {
        final list = request.url.path.endsWith('/bookings');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': list
                  ? [json]
                  : {...json, if (withRoute) 'route': routeJson},
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    final repository = RemoteBookingRepository(api);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        home: DetailPesananScreen(
          booking: bookingFromJson(json),
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> markers(WidgetTester tester) => tester
      .widget<OpenStreetMapView>(find.byType(OpenStreetMapView))
      .markers
      .map((marker) => marker.label)
      .toList();

  testWidgets('Detail Pesanan mengikuti perjalanan dari cabut sampai tiba', (
    tester,
  ) async {
    at(7, 12);
    await openDetail(tester, {...accepted, ...atMiddle});
    expect(find.text('Kira-kira jam 07.40 di titik jemputmu'), findsOneWidget);
    expect(find.text('Cabut 18 menit lagi.'), findsOneWidget);
    expect(find.textContaining('bukan posisi asli pengemudi'), findsOneWidget);
    // Belum berangkat: belum ada kendaraan di peta.
    expect(markers(tester), ['Titik jemputmu']);
    expect(find.text('Batalkan Pesanan'), findsOneWidget);

    // Layar tetap terbuka saat jam cabut lewat: kartu dan tombol ikut berganti.
    at(7, 32);
    await tester.pump(const Duration(minutes: 19));
    expect(
      find.text('Kira-kira 8 menit lagi di titik jemputmu'),
      findsOneWidget,
    );
    expect(markers(tester), ['Titik jemputmu', 'Perkiraan letak tebengan']);
    expect(find.text('Tebenganmu berangkat'), findsOneWidget);
    expect(find.text('Batalkan Pesanan'), findsNothing);

    at(7, 45);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Kira-kira 5 menit lagi sampai tujuan'), findsOneWidget);
    expect(find.text('Harusnya sudah lewat titik jemputmu.'), findsOneWidget);

    at(8, 0);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Harusnya sudah sampai tujuan'), findsOneWidget);
    expect(markers(tester), ['Titik jemputmu']);
  });

  testWidgets('Tanpa pin jemput, yang diperkirakan jam sampai tujuan', (
    tester,
  ) async {
    at(7, 35);
    await openDetail(tester, accepted);
    expect(find.text('Kira-kira 15 menit lagi sampai tujuan'), findsOneWidget);
    expect(markers(tester), ['Perkiraan letak tebengan']);
  });

  testWidgets('Hanya tampil untuk pesanan diterima yang punya jalur', (
    tester,
  ) async {
    at(7, 12);
    await openDetail(tester, atMiddle); // masih menunggu
    expect(find.byType(TripProgressCard), findsNothing);
    await openDetail(tester, {...finished, ...atMiddle});
    expect(find.byType(TripProgressCard), findsNothing);
    // Server lama belum mengirim jalur: halaman tetap utuh tanpa kartu.
    await openDetail(tester, {...accepted, ...atMiddle}, withRoute: false);
    expect(find.byType(OpenStreetMapView), findsNothing);
    expect(find.text('Batalkan Pesanan'), findsOneWidget);
  });
}
