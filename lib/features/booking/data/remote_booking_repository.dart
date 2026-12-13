import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/booking/data/booking_json.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

/// Pesanan dari REST API kelompok (`GET /bookings`, `POST /bookings`,
/// `POST /bookings/{id}/cancel`).
///
/// Mengikuti pola `RemoteRideRepository` dan `RemoteCostRepository`:
/// kegagalan dilempar sebagai `ApiException` agar ditangani ViewModel.
class RemoteBookingRepository extends BookingRepository {
  RemoteBookingRepository(this._api);

  final ApiClient _api;
  List<Booking> _bookings = const [];

  @override
  bool get isSimulation => false;

  @override
  List<Booking> get bookings => _bookings;

  @override
  List<Booking> get activeBookings =>
      List.unmodifiable(_bookings.where((b) => b.isActive));

  @override
  List<Booking> get pastBookings =>
      List.unmodifiable(_bookings.where((b) => b.isPast));

  /// [simulateError] hanya untuk latihan lokal dan diabaikan di sini.
  @override
  Future<List<Booking>> fetchBookings({bool simulateError = false}) async {
    final json = await _api.get('bookings');
    _bookings = List.unmodifiable(parseResponse(json, bookingsFromJson));
    notifyListeners();
    return _bookings;
  }

  @override
  Future<Booking> createBooking({
    required Ride ride,
    required DateTime tripDate,
    required String pickupLocation,
    int seats = 1,
    double? pickupLat,
    double? pickupLng,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final parsedRideId = int.tryParse(ride.id);
    final json = await _api.post(
      'bookings',
      body: {
        'ride_id': parsedRideId ?? ride.id,
        'trip_date': formatTripDateApi(tripDate),
        'seats': seats,
        'pickup_location': pickupLocation.trim(),
        if (pickupLat != null && pickupLng != null) ...{
          'pickup_lat': pickupLat,
          'pickup_lng': pickupLng,
        },
        if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
      },
    );
    final created = parseResponse(json, bookingFromJson);
    _bookings = List.unmodifiable([created, ..._bookings]);
    notifyListeners();
    return created;
  }

  @override
  Future<bool> cancelBooking(String bookingId) async {
    final json = await _api.post('bookings/$bookingId/cancel');
    final updated = parseResponse(json, bookingFromJson);
    _bookings = List.unmodifiable([
      for (final item in _bookings)
        if (item.id == updated.id) updated else item,
    ]);
    notifyListeners();
    return true;
  }

  @override
  Future<RoadRoute?> fetchRoute(String bookingId) async => parseResponse(
    await _api.get('bookings/$bookingId'),
    bookingRouteFromJson,
  );

  @override
  void clear() {
    _bookings = const [];
    notifyListeners();
  }

  @override
  Booking? getBookingById(String id) {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }
}
