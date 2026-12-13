class PassengerProfile {
  const PassengerProfile({
    required this.id,
    required this.name,
    required this.email,
  });
  final String id, name, email;
}

class PassengerSummary {
  const PassengerSummary({
    required this.completedTrips,
    required this.ratedTrips,
    required this.totalTripFare,
    this.confirmedPaid,
  });
  final int completedTrips, ratedTrips, totalTripFare;
  final int? confirmedPaid;
}
