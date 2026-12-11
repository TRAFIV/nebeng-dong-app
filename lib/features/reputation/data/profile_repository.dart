import '../models/passenger_profile.dart';

abstract interface class ProfileRepository {
  bool get isSimulation;
  Future<PassengerProfile> fetchProfile();
  Future<PassengerSummary> fetchSummary();
  Future<void> registerDevice(String token);
}

class LocalProfileRepository implements ProfileRepository {
  const LocalProfileRepository();
  @override
  bool get isSimulation => true;
  @override
  Future<PassengerProfile> fetchProfile() async => const PassengerProfile(
    id: 'duha',
    name: 'Duha',
    email: 'Akun lokal',
  );
  @override
  Future<PassengerSummary> fetchSummary() async => const PassengerSummary(
    completedTrips: 0,
    ratedTrips: 0,
    totalTripFare: 0,
  );
  @override
  Future<void> registerDevice(String token) async =>
      throw StateError('Notifikasi memerlukan koneksi server.');
}
