import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';

class PassengerSyncViewModel extends ViewModel {
  PassengerSyncViewModel({this.bookings, this.costs});

  final BookingRepository? bookings;
  final CostRepository? costs;
  bool _running = false;

  Future<void> sync() async {
    if (_running || isDisposed) return;
    _running = true;
    try {
      await Future.wait([
        if (bookings case final repository? when !repository.isSimulation)
          _quietly(repository.fetchBookings),
        if (costs case final repository? when !repository.isSimulation)
          _quietly(repository.fetchCostShares),
      ]);
    } finally {
      _running = false;
    }
  }

  void clear() {
    bookings?.clear();
    costs?.clear();
  }

  Future<void> _quietly(Future<Object?> Function() fetch) async {
    try {
      await fetch();
    } on Object catch (error) {
      debugPrint('Sinkronisasi latar belakang gagal: $error');
    }
  }
}
