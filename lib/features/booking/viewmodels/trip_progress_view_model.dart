import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/utils/trip_estimate.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/utils/departure.dart';

/// Perkiraan perjalanan pesanan yang diterima, diperbarui tiap beberapa detik
/// selama layarnya terbuka.
class TripProgressViewModel extends ViewModel {
  TripProgressViewModel({required this.booking, required this.repository});

  final Booking booking;
  final BookingRepository repository;

  static const _tick = Duration(seconds: 5);
  Timer? _timer;
  TripEstimate? _estimate;

  /// `null` selama jalur belum ada; layar lalu tampil tanpa kartu perkiraan.
  TripEstimate? get estimate => _estimate;

  DateTime get now => AppClock.now();
  TripPhase? get phase => _estimate?.phaseAt(now);

  GeoPoint? get pickup => booking.pickupLat == null || booking.pickupLng == null
      ? null
      : GeoPoint(booking.pickupLat!, booking.pickupLng!);

  Future<void> load() async {
    final date = booking.tripDate;
    final departure = date == null
        ? null
        : departureAt(date, booking.departureTime);
    if (departure == null) return;
    try {
      final route = await repository.fetchRoute(booking.id);
      if (isDisposed || route == null) return;
      _estimate = TripEstimate(
        route: route,
        departure: departure,
        pickup: pickup,
      );
      _timer ??= Timer.periodic(_tick, (_) => publish());
      publish();
    } on Object catch (error) {
      // Hanya pelengkap: status dan tombol pesanan tetap berfungsi.
      debugPrint('Perkiraan perjalanan tidak tersedia: $error');
    }
  }

  /// Kalimat utama sesuai tahapnya, selalu dengan kata "kira-kira".
  String get headline {
    final estimate = _estimate;
    if (estimate == null) return '';
    final pickupTime = estimate.pickupTime;
    return switch (estimate.phaseAt(now)) {
      TripPhase.beforeDeparture =>
        pickupTime == null
            ? 'Berangkat jam ${clock(estimate.departure)}'
            : 'Kira-kira jam ${clock(pickupTime)} di titik jemputmu',
      TripPhase.toPickup =>
        'Kira-kira ${_minutesUntil(pickupTime!)} lagi di titik jemputmu',
      TripPhase.toDestination =>
        'Kira-kira ${_minutesUntil(estimate.arrival)} lagi sampai tujuan',
      TripPhase.arrived => 'Harusnya sudah sampai tujuan',
    };
  }

  String get detail {
    final estimate = _estimate;
    if (estimate == null) return '';
    return switch (estimate.phaseAt(now)) {
      TripPhase.beforeDeparture => _untilDeparture(estimate.departure),
      TripPhase.toPickup => 'Siap-siap di titik jemput, ya.',
      TripPhase.toDestination =>
        estimate.pickupTime == null
            ? 'Tebenganmu sudah berangkat.'
            : 'Harusnya sudah lewat titik jemputmu.',
      TripPhase.arrived =>
        'Ongkos dan penilaian muncul setelah admin menandai selesai.',
    };
  }

  String _untilDeparture(DateTime departure) {
    final minutes = (departure.difference(now).inSeconds / 60).ceil();
    if (minutes <= 60) return 'Cabut $minutes menit lagi.';
    if (minutes < 24 * 60) return 'Cabut ${minutes ~/ 60} jam lagi.';
    return 'Cabut jam ${clock(departure)}.';
  }

  String _minutesUntil(DateTime time) {
    final minutes = (time.difference(now).inSeconds / 60).ceil();
    return minutes <= 1 ? 'semenit' : '$minutes menit';
  }

  static String clock(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}.'
      '${time.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
