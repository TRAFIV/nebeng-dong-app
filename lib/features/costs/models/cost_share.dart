enum PaymentStatus {
  unreported('Belum bayar'),
  pendingConfirmation('Menunggu konfirmasi'),
  confirmed('Lunas');

  const PaymentStatus(this.label);
  final String label;
}

enum FareStage {
  estimate('Estimasi'),

  finalized('Final'),

  unset('Belum diatur');

  const FareStage(this.label);
  final String label;
}

class CostShare {
  const CostShare({
    required this.id,
    required this.bookingId,
    required this.rideId,
    required this.driverName,
    required this.origin,
    required this.destination,
    required this.tripDate,
    required this.tripCompleted,
    this.farePerPerson,
    this.passengerCount,
    this.paymentStatus = PaymentStatus.unreported,
    this.declaredAt,
  });

  final String id;

  final String bookingId;
  final String rideId;
  final String driverName;
  final String origin;
  final String destination;
  final DateTime tripDate;
  final bool tripCompleted;

  final int? farePerPerson;

  final int? passengerCount;
  final PaymentStatus paymentStatus;

  final DateTime? declaredAt;

  bool get isFareSet => farePerPerson != null && farePerPerson! > 0;

  int? get totalFare {
    final fare = farePerPerson;
    final count = passengerCount;
    if (fare == null || count == null) return null;
    return fare * count;
  }

  FareStage get fareStage {
    if (!isFareSet) return FareStage.unset;
    return tripCompleted ? FareStage.finalized : FareStage.estimate;
  }

  CostShare copyWith({PaymentStatus? paymentStatus, DateTime? declaredAt}) =>
      CostShare(
        id: id,
        bookingId: bookingId,
        rideId: rideId,
        driverName: driverName,
        origin: origin,
        destination: destination,
        tripDate: tripDate,
        tripCompleted: tripCompleted,
        farePerPerson: farePerPerson,
        passengerCount: passengerCount,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        declaredAt: declaredAt ?? this.declaredAt,
      );
}
