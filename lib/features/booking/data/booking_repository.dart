import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';

/// Kontrak repository pemesanan tebengan dari sudut pandang penumpang (FR-05 s.d. FR-08).
/// Keputusan diterima/ditolak berasal dari backend/admin, bukan aksi ACC penumpang di aplikasi mobile.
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

  /// Jalur tebengan sebuah pesanan untuk perkiraan perjalanan; `null` bila
  /// tidak tersedia.
  Future<RoadRoute?> fetchRoute(String bookingId) async =>
      getBookingById(bookingId)?.ride?.geography?.route;

  /// Ada pesanan yang masih menunggu/diterima untuk tebengan dan tanggal ini.
  bool hasActiveBooking(String rideId, DateTime date) => bookings.any(
    (booking) =>
        booking.isActive &&
        booking.rideId == rideId &&
        booking.tripDate?.year == date.year &&
        booking.tripDate?.month == date.month &&
        booking.tripDate?.day == date.day,
  );

  /// Lupakan data akun yang keluar. Data latihan tidak terikat akun.
  void clear() {}
}
