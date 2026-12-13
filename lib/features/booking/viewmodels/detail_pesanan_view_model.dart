import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/utils/departure.dart';

class DetailPesananViewModel extends ViewModel {
  DetailPesananViewModel({required this.booking, required this.repository}) {
    repository.addListener(_onRepositoryChanged);
    _watchDeparture();
  }

  final BookingRepository repository;
  Booking booking;
  bool _isCancelling = false;
  String? _errorMessage;

  bool get isCancelling => _isCancelling;
  String? get errorMessage => _errorMessage;
  bool get canCancel => booking.canCancel;

  void _onRepositoryChanged() {
    final updated = repository.getBookingById(booking.id);
    if (updated != null && !isDisposed) {
      booking = updated;
      _watchDeparture();
      publish();
    }
  }

  Timer? _departureTimer;

  void _watchDeparture() {
    _departureTimer?.cancel();
    final date = booking.tripDate;
    if (date == null || !booking.isActive) return;
    final wait = departureAt(
      date,
      booking.departureTime,
    )?.difference(AppClock.now());
    if (wait == null || wait.isNegative || wait.inHours >= 24) return;
    _departureTimer = Timer(wait + const Duration(seconds: 1), publish);
  }

  Future<void> refresh() async {
    if (repository.isSimulation) return;
    try {
      await repository.fetchBookings();
    } on Object catch (error) {
      debugPrint('Gagal memuat ulang pesanan: $error');
    }
  }

  Future<bool> cancelBooking() async {
    if (!canCancel || _isCancelling) return false;

    _isCancelling = true;
    _errorMessage = null;
    publish();

    try {
      final success = await repository.cancelBooking(booking.id);
      if (success) {
        final updated = repository.getBookingById(booking.id);
        if (updated != null) booking = updated;
      }
      return success;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      await refresh();
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isCancelling = false;
      publish();
    }
  }

  @override
  void dispose() {
    _departureTimer?.cancel();
    repository.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
