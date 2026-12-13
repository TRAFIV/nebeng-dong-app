import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/utils/departure.dart';

class RideDetailViewModel extends ViewModel {
  RideDetailViewModel({required this.ride, this.tripDate, this.bookings}) {
    bookings?.addListener(publish);
  }

  final Ride ride;

  final DateTime? tripDate;
  final BookingRepository? bookings;

  bool _formOpen = false;
  bool _requestSent = false;

  bool get requestSent => _requestSent;

  bool get isDeparted => hasDeparted(tripDate, ride.departureTime);

  bool get alreadyBooked =>
      tripDate != null &&
      (bookings?.hasActiveBooking(ride.id, tripDate!) ?? false);

  bool get canRequest =>
      !ride.isFull &&
      !isDeparted &&
      !alreadyBooked &&
      !_requestSent &&
      !_formOpen;

  String get buttonLabel => _requestSent
      ? 'Nunggu di-ACC...'
      : alreadyBooked
      ? 'Lihat Pesananmu'
      : isDeparted
      ? 'Udah Berangkat'
      : ride.isFull
      ? 'Yah, Udah Penuh'
      : 'Ikut Nebeng!';

  bool startRequest() {
    if (isDisposed || !canRequest) return false;
    _formOpen = true;
    publish();
    return true;
  }

  void finishRequest({required bool sent}) {
    if (isDisposed) return;
    _formOpen = false;
    _requestSent = sent;
    publish();
  }

  @override
  void dispose() {
    bookings?.removeListener(publish);
    super.dispose();
  }
}
