import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

/// Tebengan beserta tanggal yang dicari penumpang, dibawa dari Hasil ke Info
/// Tebengan lalu Ajukan Tebengan supaya tanggalnya tidak dipilih dua kali.
class RideTrip {
  const RideTrip({required this.ride, this.date, this.pickup});

  final Ride ride;

  /// Tanggal berangkat tanpa jam; `null` bila dibuka tanpa pencarian.
  final DateTime? date;

  /// "Dari" yang dicari penumpang, jadi titik jemput awal di form.
  final MapLocation? pickup;
}
