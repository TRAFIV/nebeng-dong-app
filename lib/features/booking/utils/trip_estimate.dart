import 'package:praktikum_mobile/shared/maps/models/map_location.dart';

/// Tahap perjalanan menurut jadwal.
enum TripPhase { beforeDeparture, toPickup, toDestination, arrived }

/// Perkiraan perjalanan dari jam cabut dan lama tempuh rute.
///
/// Bukan GPS: pengemudi tidak memakai aplikasi, jadi posisi aslinya tidak
/// diketahui. Kecepatan dianggap rata sepanjang jalur.
class TripEstimate {
  TripEstimate({required this.route, required this.departure, GeoPoint? pickup})
    : pickupFraction = pickup == null ? null : route.nearestTo(pickup).fraction;

  final RoadRoute route;
  final DateTime departure;

  /// Letak titik jemput di sepanjang jalur; `null` bila tidak punya pin.
  final double? pickupFraction;

  Duration _after(double fraction) =>
      Duration(seconds: (route.durationSeconds * fraction).round());

  DateTime get arrival => departure.add(_after(1));

  DateTime? get pickupTime =>
      pickupFraction == null ? null : departure.add(_after(pickupFraction!));

  /// Bagian perjalanan yang sudah ditempuh, 0 sampai 1.
  double progressAt(DateTime now) {
    if (route.durationSeconds <= 0) return now.isBefore(departure) ? 0 : 1;
    final elapsed = now.difference(departure).inSeconds;
    return (elapsed / route.durationSeconds).clamp(0.0, 1.0);
  }

  GeoPoint positionAt(DateTime now) => route.pointAt(progressAt(now));

  TripPhase phaseAt(DateTime now) {
    if (now.isBefore(departure)) return TripPhase.beforeDeparture;
    if (!now.isBefore(arrival)) return TripPhase.arrived;
    final pickup = pickupTime;
    if (pickup != null && now.isBefore(pickup)) return TripPhase.toPickup;
    return TripPhase.toDestination;
  }
}
