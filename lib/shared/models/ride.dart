import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';

class Ride {
  const Ride({
    required this.id,
    this.driverId,
    required this.driverName,
    required this.driverRating,
    required this.driverTripCount,
    required this.origin,
    required this.destination,
    required this.schedule,
    required this.departureTime,
    required this.seatCapacity,
    required this.seatsAvailable,
    required this.farePerPerson,
    this.geography,
    this.scheduleDays,
    this.runDate,
    this.vehicleType,
  });

  final String id;
  final String? driverId;
  final String driverName;
  final double driverRating;
  final int driverTripCount;
  final String origin;
  final String destination;

  final String schedule;

  final String departureTime;
  final int seatCapacity;
  final int seatsAvailable;

  final int farePerPerson;
  final RideGeography? geography;

  final Set<int>? scheduleDays;

  final DateTime? runDate;

  bool get isOneOff => runDate != null;

  final VehicleKind? vehicleType;

  bool get isFull => seatsAvailable <= 0;

  VehicleKind get vehicle =>
      vehicleType ?? VehicleKind.fromSeatCapacity(seatCapacity);
}
