import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';

import '../data/profile_repository.dart';
import '../models/passenger_profile.dart';
import '../data/rating_repository.dart';
import '../models/trip_rating.dart';

class ProfileViewModel extends ViewModel {
  ProfileViewModel(this.repository, {this.ratingRepository});
  final ProfileRepository repository;
  final RatingRepository? ratingRepository;
  List<RatingTrip> _trips = const [];
  List<RatingTrip> get previewTrips => List.unmodifiable(
    [
      ..._trips.where((trip) => ratingFor(trip) == null),
      ..._trips.where((trip) => ratingFor(trip) != null),
    ].take(3),
  );
  TripRating? ratingFor(RatingTrip trip) =>
      ratingRepository?.forTrip(trip, profile!.id);
  String? ratingsError;
  int? get completedTrips => repository.isSimulation
      ? (ratingsError == null && ratingRepository != null
            ? _trips.length
            : null)
      : summary?.completedTrips;
  int? get ratedTrips => repository.isSimulation
      ? (ratingsError == null && ratingRepository != null
            ? _trips.where((trip) => ratingFor(trip) != null).length
            : null)
      : summary?.ratedTrips;
  PassengerProfile? profile;
  PassengerSummary? summary;
  bool loading = false;
  String? error;
  String? summaryError;

  Future<void> load() async {
    if (isDisposed || loading) return;
    loading = true;
    error = null;
    summaryError = null;
    ratingsError = null;
    _trips = const [];
    profile = null;
    summary = null;
    publish();
    try {
      final user = await repository.fetchProfile();
      if (isDisposed) return;
      profile = user;
      try {
        final recap = await repository.fetchSummary();
        if (!isDisposed) summary = recap;
      } catch (e) {
        if (!isDisposed) {
          summaryError = e is ApiException
              ? e.message
              : 'Rekap belum bisa dimuat. Tarik layar untuk mencoba lagi.';
        }
      }
      if (ratingRepository != null && !isDisposed) {
        try {
          await ratingRepository!.load();
          if (!isDisposed) {
            _trips = List.unmodifiable(
              ratingRepository!
                  .tripsFor(user.id)
                  .where((trip) => trip.completed),
            );
          }
        } catch (e) {
          if (!isDisposed) {
            ratingsError = e is ApiException
                ? e.message
                : 'Penilaian belum bisa dimuat. Coba lagi, ya.';
          }
        }
      }
    } catch (e) {
      if (!isDisposed) {
        error = e is ApiException
            ? e.message
            : 'Profil belum bisa dimuat. Coba lagi, ya.';
      }
    } finally {
      loading = false;
      publish();
    }
  }
}
