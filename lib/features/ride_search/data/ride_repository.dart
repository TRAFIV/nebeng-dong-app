import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

abstract class RideRepository extends ChangeNotifier {
  bool get isSimulation;
  List<Ride> get rides;

  Future<List<Ride>> fetchRides({DateTime? date, bool simulateError = false});
}
