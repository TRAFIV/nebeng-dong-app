import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

/// Passenger read contract; driver mutations are deliberately not exposed.
/// Replace local data with an API adapter only after the team agrees its contract.
abstract class RideRepository extends ChangeNotifier {
  bool get isSimulation;
  List<Ride> get rides;

  /// [date] menentukan hari jalan dan sisa kursi yang dihitung server; `null`
  /// = tanggal jalan terdekat. [simulateError] hanya untuk latihan data lokal.
  Future<List<Ride>> fetchRides({DateTime? date, bool simulateError = false});
}
