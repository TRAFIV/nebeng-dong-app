import 'package:praktikum_mobile/features/ride_search/models/ride_search_request.dart';
import 'package:praktikum_mobile/features/ride_search/models/ride_filter.dart';
import 'package:praktikum_mobile/features/ride_search/utils/route_matcher.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';

class MatchedRide {
  const MatchedRide(this.ride, this.match);
  final Ride ride;
  final RouteMatch match;

  double get walkMeters => match.pickupDeviation;

  int? get pickupEtaMinute {
    final departure = parseDepartureMinute(ride.departureTime);
    final geography = ride.geography;
    if (departure == null || geography == null) return null;
    final minutes = geography.route.durationSeconds / 60 * match.pickupFraction;
    return departure + minutes.round();
  }
}

String formatMinuteOfDay(int minute) {
  final wrapped = minute % (24 * 60);
  final hours = (wrapped ~/ 60).toString().padLeft(2, '0');
  final minutes = (wrapped % 60).toString().padLeft(2, '0');
  return '$hours.$minutes';
}

List<MatchedRide> matchPassengerRideDetails(
  Iterable<Ride> rides,
  RideSearchRequest request,
  RideFilter filter,
) {
  final matches = <MatchedRide>[];
  for (final ride in rides) {
    if (!filter.matches(ride) || ride.geography == null) continue;
    final match = RouteMatcher.match(
      ride.geography!.route,
      request.origin.point,
      request.destination.point,
    );
    if (match != null) matches.add(MatchedRide(ride, match));
  }
  matches.sort(
    (a, b) => a.match.totalDeviation.compareTo(b.match.totalDeviation),
  );
  return matches;
}

List<Ride> matchPassengerRides(
  Iterable<Ride> rides,
  RideSearchRequest request,
  RideFilter filter,
) => matchPassengerRideDetails(
  rides,
  request,
  filter,
).map((item) => item.ride).toList();
