import 'package:praktikum_mobile/shared/utils/departure.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';

/// Status pemesanan tebengan oleh penumpang (FR-05, FR-08).
enum BookingStatus {
  menunggu,
  diterima,
  ditolak,
  dibatalkan;

  String get label => switch (this) {
    BookingStatus.menunggu => 'Menunggu',
    BookingStatus.diterima => 'Diterima',
    BookingStatus.ditolak => 'Ditolak',
    BookingStatus.dibatalkan => 'Dibatalkan',
  };

  StatusTone get tone => switch (this) {
    BookingStatus.diterima => StatusTone.success,
    BookingStatus.menunggu => StatusTone.warning,
    BookingStatus.ditolak => StatusTone.neutral,
    BookingStatus.dibatalkan => StatusTone.neutral,
  };
}

/// Status perjalanan terkait pesanan (keputusan #15).
enum BookingTripStatus {
  scheduled,
  completed;

  String get label => switch (this) {
    BookingTripStatus.scheduled => 'Dijadwalkan',
    BookingTripStatus.completed => 'Selesai',
  };
}

/// Riwayat linimasa status pesanan (FR-07).
/// Waktu yang belum terjadi bernilai `null` dan ditampilkan `-` di UI.
class BookingTimeline {
  const BookingTimeline({
    required this.requestSentTime,
    this.decisionTime,
    this.cancelledTime,
  });

  final String requestSentTime;
  final String? decisionTime;
  final String? cancelledTime;

  BookingTimeline copyWith({
    String? requestSentTime,
    String? decisionTime,
    String? cancelledTime,
  }) {
    return BookingTimeline(
      requestSentTime: requestSentTime ?? this.requestSentTime,
      decisionTime: decisionTime ?? this.decisionTime,
      cancelledTime: cancelledTime ?? this.cancelledTime,
    );
  }
}

/// Entitas pemesanan tebengan dari sisi penumpang (FR-05 s.d. FR-08).
class Booking {
  const Booking({
    required this.id,
    required this.rideId,
    required this.driverName,
    required this.driverRating,
    required this.driverTripCount,
    required this.schedule,
    required this.origin,
    required this.destination,
    required this.pickupLocation,
    this.note,
    required this.status,
    required this.timeline,
    required this.updatedAtLabel,
    this.tripDate,
    this.departureTime = '',
    this.seats = 1,
    this.farePerPerson = 0,
    this.vehicleType,
    this.pickupLat,
    this.pickupLng,
    this.tripStatus = BookingTripStatus.scheduled,
    this.costShareId,
    this.tripId,
    this.ratingScore,
    this.ride,
  });

  final String id;
  final String rideId;
  final String driverName;
  final double driverRating;
  final int driverTripCount;
  final String schedule;
  final String origin;
  final String destination;
  final String pickupLocation;
  final String? note;
  final BookingStatus status;
  final BookingTimeline timeline;
  final String updatedAtLabel;
  final DateTime? tripDate;
  final String departureTime;
  final int seats;
  final int farePerPerson;
  final VehicleKind? vehicleType;
  final double? pickupLat;
  final double? pickupLng;
  final BookingTripStatus tripStatus;

  /// ID baris ongkos Modul 3 (keputusan #15); `null` bila belum terbentuk.
  final String? costShareId;

  /// ID perjalanan Modul 4 (`trips.id`); `null` bila belum terbentuk.
  final String? tripId;

  /// Bintang yang sudah diberikan penumpang; `null` = belum dinilai.
  final int? ratingScore;
  final Ride? ride;

  bool get isTripCompleted => tripStatus == BookingTripStatus.completed;

  bool get isActive =>
      (status == BookingStatus.menunggu || status == BookingStatus.diterima) &&
      !isTripCompleted;

  bool get isPast => !isActive;

  /// Jam cabut pada tanggal pesanan ini sudah lewat.
  bool get isDeparted => hasDeparted(tripDate, departureTime);

  /// Diterima dan sudah berangkat, tinggal ditandai selesai oleh admin.
  bool get isOnTheWay =>
      status == BookingStatus.diterima && !isTripCompleted && isDeparted;

  /// Status yang ditampilkan ke penumpang, termasuk selesai dan berangkat.
  (String, StatusTone) get displayStatus {
    if (isTripCompleted) return (tripStatus.label, StatusTone.success);
    if (isOnTheWay) return ('Berangkat', StatusTone.brand);
    return (status.label, status.tone);
  }

  /// Pesanan diterima tidak bisa dibatalkan lagi setelah berangkat, karena
  /// ongkosnya sudah jadi kewajiban.
  bool get canCancel => isActive && !isOnTheWay;

  bool get canViewCost =>
      isTripCompleted && costShareId != null && costShareId!.isNotEmpty;

  bool get isRated => ratingScore != null;

  /// Satu perjalanan hanya bisa dinilai sekali.
  bool get canRateDriver =>
      isTripCompleted && !isRated && tripId != null && tripId!.isNotEmpty;

  Booking copyWith({
    String? id,
    String? rideId,
    String? driverName,
    double? driverRating,
    int? driverTripCount,
    String? schedule,
    String? origin,
    String? destination,
    String? pickupLocation,
    String? note,
    BookingStatus? status,
    BookingTimeline? timeline,
    String? updatedAtLabel,
    DateTime? tripDate,
    String? departureTime,
    int? seats,
    int? farePerPerson,
    VehicleKind? vehicleType,
    double? pickupLat,
    double? pickupLng,
    BookingTripStatus? tripStatus,
    String? costShareId,
    String? tripId,
    int? ratingScore,
    Ride? ride,
  }) {
    return Booking(
      id: id ?? this.id,
      rideId: rideId ?? this.rideId,
      driverName: driverName ?? this.driverName,
      driverRating: driverRating ?? this.driverRating,
      driverTripCount: driverTripCount ?? this.driverTripCount,
      schedule: schedule ?? this.schedule,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      note: note ?? this.note,
      status: status ?? this.status,
      timeline: timeline ?? this.timeline,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
      tripDate: tripDate ?? this.tripDate,
      departureTime: departureTime ?? this.departureTime,
      seats: seats ?? this.seats,
      farePerPerson: farePerPerson ?? this.farePerPerson,
      vehicleType: vehicleType ?? this.vehicleType,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      tripStatus: tripStatus ?? this.tripStatus,
      costShareId: costShareId ?? this.costShareId,
      tripId: tripId ?? this.tripId,
      ratingScore: ratingScore ?? this.ratingScore,
      ride: ride ?? this.ride,
    );
  }
}
