import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';

abstract class BookingRepository extends ChangeNotifier {
  bool get isSimulation;
  List<Booking> get bookings;
  List<Booking> get activeBookings;
  List<Booking> get pastBookings;

  Future<List<Booking>> fetchBookings({bool simulateError = false});

  Future<Booking> createBooking({
    required Ride ride,
    required DateTime tripDate,
    required String pickupLocation,
    int seats = 1,
    double? pickupLat,
    double? pickupLng,
    String? note,
  });

  Future<bool> cancelBooking(String bookingId);

  Booking? getBookingById(String id);

  Future<RoadRoute?> fetchRoute(String bookingId) async =>
      getBookingById(bookingId)?.ride?.geography?.route;

  bool hasActiveBooking(String rideId, DateTime date) => bookings.any(
    (booking) =>
        booking.isActive &&
        booking.rideId == rideId &&
        booking.tripDate?.year == date.year &&
        booking.tripDate?.month == date.month &&
        booking.tripDate?.day == date.day,
  );

  void clear() {}
}
