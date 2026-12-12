import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/utils/departure.dart';

/// Info Tebengan: hanya menampilkan tebengan dan membuka form pengajuan.
///
/// Titik jemput dan catatan diisi di Ajukan Tebengan, jadi layar ini tidak
/// menyimpan isian apa pun. Tombolnya mengikuti keadaan: penuh, sudah
/// berangkat, atau sudah dipesan untuk [tripDate].
class RideDetailViewModel extends ViewModel {
  RideDetailViewModel({required this.ride, this.tripDate, this.bookings}) {
    bookings?.addListener(publish);
  }

  final Ride ride;

  /// Tanggal yang dicari penumpang; `null` bila dibuka tanpa pencarian.
  final DateTime? tripDate;
  final BookingRepository? bookings;

  bool _formOpen = false;
  bool _requestSent = false;

  /// True setelah Ajukan Tebengan benar-benar mengirim pesanan.
  bool get requestSent => _requestSent;

  bool get isDeparted => hasDeparted(tripDate, ride.departureTime);

  /// Penumpang sudah punya pesanan aktif untuk tebengan dan tanggal ini.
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

  /// Dipanggil sebelum membuka Ajukan Tebengan. False bila tidak boleh
  /// (penuh, berangkat, sudah dipesan, atau ketukan ganda).
  bool startRequest() {
    if (isDisposed || !canRequest) return false;
    _formOpen = true;
    publish();
    return true;
  }

  /// Dipanggil setelah Ajukan Tebengan ditutup. [sent] false berarti pengguna
  /// kembali tanpa mengirim, sehingga tombol bisa dipakai lagi.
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
