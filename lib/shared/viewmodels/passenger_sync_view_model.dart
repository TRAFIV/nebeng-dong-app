import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';

/// Mengambil ulang pesanan dan ongkos diam-diam, tanpa layar loading.
///
/// Admin mengubah data di server selagi aplikasi terbuka. Layar mana pun yang
/// sedang tampil mendengarkan repository, jadi status dan tombolnya langsung
/// ikut berubah. Data latihan tidak punya server, jadi dilewati.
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

  /// Keluar atau sesi habis: data akun ini tidak boleh terlihat akun berikutnya.
  void clear() {
    bookings?.clear();
    costs?.clear();
  }

  /// Gagal di latar belakang tidak mengganggu; layarnya tetap menampilkan data
  /// terakhir dan bisa ditarik untuk memuat ulang.
  Future<void> _quietly(Future<Object?> Function() fetch) async {
    try {
      await fetch();
    } on Object catch (error) {
      debugPrint('Sinkronisasi latar belakang gagal: $error');
    }
  }
}
