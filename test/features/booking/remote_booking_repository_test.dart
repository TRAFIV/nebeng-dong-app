import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/core/di/booking_repository_scope.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/remote_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';

/// Contoh satu pesanan sesuai `docs/api/kontrak-api.md` bagian 4.2.
const bookingJson = {
  'id': 21,
  'ride_id': 7,
  'cost_share_id': 12,
  'trip_id': 15,
  'driver': {
    'name': 'Taris Rafivdean',
    'rating': 4.8,
    'trip_count': 32,
    'vehicle_type': 'car',
  },
  'origin': 'Jl. Khatib Sulaiman',
  'destination': 'Kampus Unand Limau Manis',
  'trip_date': '2026-12-12',
  'departure_time': '07.30',
  'seats': 1,
  'fare_per_person': 5000,
  'pickup_location': 'Halte Trans Padang Ulak Karang',
  'pickup_lat': -0.910215,
  'pickup_lng': 100.35512,
  'note': 'Pakai jaket hijau',
  'status': 'accepted',
  'trip_status': 'completed',
  'created_at': '2026-12-10T07:12:00+07:00',
  'decided_at': '2026-12-10T07:15:00+07:00',
  'cancelled_at': null,
  'updated_at': '2026-12-10T09:00:00+07:00',
};

const sampleRide = Ride(
  id: '7',
  driverName: 'Taris Rafivdean',
  driverRating: 4.8,
  driverTripCount: 32,
  origin: 'Jl. Khatib Sulaiman',
  destination: 'Kampus Unand Limau Manis',
  schedule: 'Senin–Jumat',
  departureTime: '07.30',
  seatCapacity: 3,
  seatsAvailable: 2,
  farePerPerson: 5000,
);

http.Response jsonResponse(Object body, {int status = 200}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ApiClient apiWithHandler(Future<http.Response> Function(http.Request) handler) {
  final api = ApiClient(
    baseUrl: Uri.parse('https://server.test/api/v1'),
    tokenStore: MemoryTokenStore('token-uji'),
    client: MockClient(handler),
  );
  addTearDown(api.close);
  return api;
}

void main() {
  test('GET /bookings dibaca menjadi Booking lengkap termasuk trip_id dan cost_share_id', () async {
    final repo = RemoteBookingRepository(
      apiWithHandler((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/bookings');
        expect(request.headers['Authorization'], 'Bearer token-uji');
        return jsonResponse({
          'data': [bookingJson],
        });
      }),
    );

    final bookings = await repo.fetchBookings();

    expect(repo.isSimulation, isFalse);
    expect(repo.bookings, same(bookings));
    final item = bookings.single;
    expect(item.id, '21');
    expect(item.rideId, '7');
    expect(item.costShareId, '12');
    expect(item.tripId, '15');
    expect(item.driverName, 'Taris Rafivdean');
    expect(item.vehicleType, VehicleKind.car);
    expect(item.seats, 1);
    expect(item.pickupLocation, 'Halte Trans Padang Ulak Karang');
    expect(item.pickupLat, -0.910215);
    expect(item.pickupLng, 100.35512);
    expect(item.status, BookingStatus.diterima);
    expect(item.tripStatus, BookingTripStatus.completed);
    expect(item.canViewCost, isTrue);
    expect(item.canRateDriver, isTrue);
    expect(item.canCancel, isFalse);
  });

  test(
    'kolom wajib hilang menghasilkan ApiException.invalidResponse',
    () async {
      final broken = Map<String, Object?>.of(bookingJson)
        ..remove('pickup_location');
      final repo = RemoteBookingRepository(
        apiWithHandler(
          (_) async => jsonResponse({
            'data': [broken],
          }),
        ),
      );

      await expectLater(
        repo.fetchBookings(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalidResponse,
          ),
        ),
      );
    },
  );

  test('POST /bookings mengirim trip_date, seats, koordinat pin dan menambah daftar', () async {
    Map<String, Object?>? sentBody;
    final createdJson = Map<String, Object?>.of(bookingJson)
      ..['id'] = 22
      ..['status'] = 'waiting'
      ..['trip_status'] = 'scheduled'
      ..['cost_share_id'] = null
      ..['trip_id'] = null
      ..['decided_at'] = null;

    final repo = RemoteBookingRepository(
      apiWithHandler((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/bookings');
        sentBody = jsonDecode(request.body) as Map<String, Object?>;
        return jsonResponse({'data': createdJson}, status: 201);
      }),
    );

    final created = await repo.createBooking(
      ride: sampleRide,
      tripDate: DateTime(2026, 12, 12),
      pickupLocation: 'Halte Trans Padang Ulak Karang',
      pickupLat: -0.910215,
      pickupLng: 100.35512,
      note: 'Pakai jaket hijau',
    );

    expect(sentBody, {
      'ride_id': 7,
      'trip_date': '2026-12-12',
      'seats': 1,
      'pickup_location': 'Halte Trans Padang Ulak Karang',
      'pickup_lat': -0.910215,
      'pickup_lng': 100.35512,
      'note': 'Pakai jaket hijau',
    });
    expect(created.id, '22');
    expect(created.status, BookingStatus.menunggu);
    expect(created.timeline.decisionTime, isNull);
    expect(repo.activeBookings.first.id, '22');
  });

  test('POST /bookings/{id}/cancel memperbarui status di cache dan 409 melempar ApiException', () async {
    final waitingJson = Map<String, Object?>.of(bookingJson)
      ..['status'] = 'waiting'
      ..['trip_status'] = 'scheduled'
      ..['decided_at'] = null;
    final cancelledJson = Map<String, Object?>.of(waitingJson)
      ..['status'] = 'cancelled'
      ..['cancelled_at'] = '2026-12-10T08:00:00+07:00';

    var callCount = 0;
    final repo = RemoteBookingRepository(
      apiWithHandler((request) async {
        callCount++;
        if (callCount == 1) {
          return jsonResponse({
            'data': [waitingJson],
          });
        }
        if (callCount == 2) {
          expect(request.url.path, '/api/v1/bookings/21/cancel');
          return jsonResponse({'data': cancelledJson});
        }
        return jsonResponse({
          'message': 'Pesanan ini sudah dibatalkan.',
        }, status: 409);
      }),
    );

    await repo.fetchBookings();
    expect(await repo.cancelBooking('21'), isTrue);
    expect(repo.getBookingById('21')?.status, BookingStatus.dibatalkan);
    expect(repo.getBookingById('21')?.timeline.cancelledTime, isNotNull);

    await expectLater(
      repo.cancelBooking('21'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.conflict)
            .having(
              (e) => e.message,
              'message',
              'Pesanan ini sudah dibatalkan.',
            ),
      ),
    );
  });

  testWidgets(
    'BookingRepositoryProvider memilih Remote saat ApiClient tersedia dan Local saat null',
    (tester) async {
      BookingRepository? resolved;
      Widget probe() => Builder(
        builder: (context) {
          resolved = BookingRepositoryScope.maybeOf(context);
          return const SizedBox.shrink();
        },
      );

      await tester.pumpWidget(
        ApiClientProvider(
          client: null,
          tokenStore: MemoryTokenStore(),
          child: BookingRepositoryProvider(child: probe()),
        ),
      );
      expect(resolved, isA<LocalBookingRepository>());

      final api = apiWithHandler((_) async => jsonResponse({'data': []}));
      await tester.pumpWidget(
        ApiClientProvider(
          key: const ValueKey('remote'),
          client: api,
          tokenStore: MemoryTokenStore(),
          child: BookingRepositoryProvider(child: probe()),
        ),
      );
      expect(resolved, isA<RemoteBookingRepository>());
    },
  );
}
