import 'package:praktikum_mobile/shared/utils/trip_date_format.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';

import '../models/passenger_profile.dart';
import '../models/trip_rating.dart';

String _id(JsonMap json, String key) {
  final value = json[key];
  if (value is int && value > 0) return value.toString();
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('ID $key tidak valid.');
}

PassengerProfile profileFromJson(Object? value) {
  final json = asJsonMap(value);
  return PassengerProfile(
    id: _id(json, 'id'),
    name: json.read<String>('name'),
    email: json.read<String>('email'),
  );
}

PassengerSummary summaryFromJson(Object? value) {
  final json = asJsonMap(value);
  final summary = PassengerSummary(
    completedTrips: json.read<int>('completed_trips'),
    ratedTrips: json.read<int>('rated_trips'),
    totalTripFare: json.read<int>('total_trip_fare'),
    confirmedPaid: json.read<bool>('cost_summary_available')
        ? json.read<int>('confirmed_paid')
        : null,
  );
  if (summary.completedTrips < 0 ||
      summary.ratedTrips < 0 ||
      summary.ratedTrips > summary.completedTrips ||
      summary.totalTripFare < 0 ||
      (summary.confirmedPaid ?? 0) < 0) {
    throw const FormatException('Rekap penumpang tidak valid.');
  }
  return summary;
}

({RatingTrip trip, TripRating? rating}) tripFromJson(Object? value) {
  final json = asJsonMap(value);
  final driver = json.readMap('driver');
  final status = json.read<String>('status');
  if (status != 'completed' && status != 'scheduled') {
    throw const FormatException('Status perjalanan tidak valid.');
  }
  final date = DateTime.parse(json.read<String>('trip_date'));
  final fare = json.read<int>('fare');
  if (fare < 0) throw const FormatException('Ongkos perjalanan tidak valid.');
  final trip = RatingTrip(
    id: _id(json, 'id'),
    driverId: _id(driver, 'id'),
    driverName: driver.read<String>('name'),
    passengerId: _id(json, 'passenger_id'),
    origin: json.read<String>('origin'),
    destination: json.read<String>('destination'),
    dateLabel: formatTripDate(date),
    tripDate: date.toIso8601String().split('T').first,
    fare: fare,
    completed: status == 'completed',
  );
  final rawRating = json['rating'];
  TripRating? rating;
  if (rawRating != null) {
    final data = asJsonMap(rawRating);
    final score = data.read<int>('score');
    final comment = data.read<String>('comment');
    if (score < 1 || score > 5 || comment.length > 200 || !trip.completed) {
      throw const FormatException('Penilaian tidak valid.');
    }
    rating = TripRating(
      tripId: trip.id,
      raterId: trip.passengerId,
      targetId: trip.driverId,
      score: score,
      comment: comment,
    );
  }
  return (trip: trip, rating: rating);
}
