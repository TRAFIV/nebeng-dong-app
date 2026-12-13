import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';

/// Membaca satu pesanan dari JSON server. Bentuknya mengikuti
/// `docs/api/kontrak-api.md` bagian 4.2 (`GET /bookings`, `POST /bookings`).
///
/// Pembaca disimpan di folder data, bukan di model, supaya model tetap bebas
/// dari detail server dan bisa dipakai data lokal maupun server.
Booking bookingFromJson(Object? value) {
  final json = asJsonMap(value);
  final driver = json.readMap('driver');
  final tripDate = DateTime.parse(json.read<String>('trip_date'));
  final departureTime = json.read<String>('departure_time');
  final createdAt = _parseDateTime(json.readOrNull<String>('created_at'));
  final decidedAt = _parseDateTime(json.readOrNull<String>('decided_at'));
  final cancelledAt = _parseDateTime(json.readOrNull<String>('cancelled_at'));
  final updatedAt = _parseDateTime(json.readOrNull<String>('updated_at'));

  return Booking(
    id: json.read<Object>('id').toString(),
    rideId: json.read<Object>('ride_id').toString(),
    costShareId: json.readOrNull<Object>('cost_share_id')?.toString(),
    tripId: json.readOrNull<Object>('trip_id')?.toString(),
    ratingScore: json.readOrNull<int>('rating_score'),
    driverName: driver.read<String>('name'),
    driverRating: driver.readDouble('rating'),
    driverTripCount: driver.read<int>('trip_count'),
    vehicleType: _vehicleFromJson(driver.readOrNull<String>('vehicle_type')),
    origin: json.read<String>('origin'),
    destination: json.read<String>('destination'),
    tripDate: tripDate,
    departureTime: departureTime,
    schedule: formatBookingSchedule(tripDate, departureTime),
    seats: json.readOrNull<int>('seats') ?? 1,
    farePerPerson: json.readOrNull<int>('fare_per_person') ?? 0,
    pickupLocation: json.read<String>('pickup_location'),
    pickupLat: _doubleOrNull(json['pickup_lat']),
    pickupLng: _doubleOrNull(json['pickup_lng']),
    note: json.readOrNull<String>('note'),
    status: _statusFromJson(json.read<String>('status')),
    tripStatus: _tripStatusFromJson(
      json.readOrNull<String>('trip_status') ?? 'scheduled',
    ),
    timeline: BookingTimeline(
      requestSentTime: _formatTime(createdAt) ?? '-',
      decisionTime: _formatTime(decidedAt),
      cancelledTime: _formatTime(cancelledAt),
    ),
    updatedAtLabel: updatedAt == null
        ? '-'
        : 'Diperbarui ${_formatTime(updatedAt)}',
  );
}

/// Jalur di `GET /bookings/{id}`; `null` bila server belum mengirimnya.
RoadRoute? bookingRouteFromJson(Object? value) {
  final route = asJsonMap(value).readOrNull<JsonMap>('route');
  if (route == null) return null;
  return RoadRoute(
    points: route.read<List<Object?>>('coordinates').map(GeoPoint.fromGeoJson),
    distanceMeters: route.readDouble('distance_m'),
    durationSeconds: route.readDouble('duration_s'),
  );
}

List<Booking> bookingsFromJson(Object? value) =>
    asJsonMapList(value).map(bookingFromJson).toList();

/// Format tanggal keberangkatan untuk payload `trip_date` (`YYYY-MM-DD`).
String formatTripDateApi(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Format ringkas jadwal untuk kartu & detail pesanan, mis. `Sab, 12 Des · 07.30`.
String formatBookingSchedule(DateTime date, String departureTime) {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final datePart =
      '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  return departureTime.isEmpty ? datePart : '$datePart · $departureTime';
}

BookingStatus _statusFromJson(String value) => switch (value) {
  'accepted' => BookingStatus.diterima,
  'rejected' => BookingStatus.ditolak,
  'cancelled' => BookingStatus.dibatalkan,
  _ => BookingStatus.menunggu,
};

BookingTripStatus _tripStatusFromJson(String value) => switch (value) {
  'completed' => BookingTripStatus.completed,
  _ => BookingTripStatus.scheduled,
};

VehicleKind? _vehicleFromJson(String? value) => switch (value) {
  'motor' => VehicleKind.motor,
  'car' => VehicleKind.car,
  _ => null,
};

DateTime? _parseDateTime(String? value) =>
    value == null || value.trim().isEmpty ? null : DateTime.parse(value);

String? _formatTime(DateTime? value) {
  if (value == null) return null;
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour.$minute';
}

double? _doubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw FormatException(
    'Koordinat harus berupa angka, bukan ${value.runtimeType}',
  );
}
