import '../models/trip_rating.dart';

class RatingException implements Exception {
  const RatingException(this.message);
  final String message;
}

abstract interface class RatingRepository {
  List<RatingTrip> tripsFor(String userId);
  Future<void> load();
  TripRating? forTrip(RatingTrip trip, String userId);
  Future<TripRating> save({
    required RatingTrip trip,
    required String userId,
    required int score,
    required String comment,
  });
  Future<void> resetDemo();
}
