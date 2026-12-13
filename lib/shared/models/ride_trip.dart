import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

class RideTrip {
  const RideTrip({required this.ride, this.date, this.pickup});

  final Ride ride;

  final DateTime? date;

  final MapLocation? pickup;
}
