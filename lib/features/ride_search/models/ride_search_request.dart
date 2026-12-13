import 'package:praktikum_mobile/features/ride_search/models/ride_filter.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';

class RideSearchRequest {
  const RideSearchRequest({
    required this.origin,
    required this.destination,
    this.filter = const RideFilter(),
    this.date,
    this.time,
  });
  final MapLocation origin;
  final MapLocation destination;
  final RideFilter filter;

  final DateTime? date;

  final int? time;
}
