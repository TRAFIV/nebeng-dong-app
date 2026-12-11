import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';

import '../models/trip_rating.dart';
import 'rating_repository.dart';
import 'reputation_json.dart';

class RemoteRatingRepository implements RatingRepository {
  RemoteRatingRepository(this._api);
  final ApiClient _api;
  List<RatingTrip> _trips = const [];
  Map<String, TripRating> _ratings = {};
  int _generation = 0;

  // Server menentukan pemilik dari token, bukan parameter userId dari klien.
  @override
  List<RatingTrip> tripsFor(String userId) =>
      List.unmodifiable(_trips.where((trip) => trip.passengerId == userId));
  @override
  TripRating? forTrip(RatingTrip trip, String userId) =>
      trip.passengerId == userId ? _ratings[trip.id] : null;
  @override
  Future<void> load() async {
    final generation = ++_generation;
    _trips = const [];
    _ratings = {};
    final json = await _api.get('trips', query: {'status': 'completed'});
    final records = parseResponse(
      json,
      (value) => asJsonMapList(value).map(tripFromJson).toList(),
    );
    if (generation != _generation) return;
    _trips = List.unmodifiable(records.map((item) => item.trip));
    _ratings = {
      for (final item in records)
        if (item.rating != null) item.trip.id: item.rating!,
    };
  }

  @override
  Future<TripRating> save({
    required RatingTrip trip,
    required String userId,
    required int score,
    required String comment,
  }) async {
    final generation = _generation;
    final json = await _api.post(
      'trips/${Uri.encodeComponent(trip.id)}/rating',
      body: {'score': score, 'comment': comment.trim()},
    );
    final result = parseResponse(json, (value) {
      final item = tripFromJson(value);
      if (item.trip.id != trip.id || item.rating == null) {
        throw const FormatException('Hasil rating tidak sesuai perjalanan.');
      }
      return item.rating!;
    });
    if (generation == _generation) _ratings[trip.id] = result;
    return result;
  }

  @override
  Future<void> resetDemo() async => throw const RatingException(
    'Data server tidak dapat direset dari aplikasi.',
  );
}
