import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';

/// Membaca satu ongkos dari JSON server. Bentuknya mengikuti
/// `docs/api/kontrak-api.md` bagian Ongkos (`GET /cost-shares`).
///
/// Pembaca disimpan di folder data, bukan di model, supaya model tetap bebas
/// dari detail server dan bisa dipakai data lokal maupun server.
CostShare costShareFromJson(Object? value) {
  final json = asJsonMap(value);
  return CostShare(
    id: json.read<Object>('id').toString(),
    // Belum FK ke tabel pesanan (Modul 2 belum siap); kosong bila null.
    bookingId: json.readOrNull<Object>('booking_id')?.toString() ?? '',
    rideId: json.read<Object>('ride_id').toString(),
    driverName: json.read<String>('driver_name'),
    origin: json.read<String>('origin'),
    destination: json.read<String>('destination'),
    tripDate: DateTime.parse(json.read<String>('trip_date')),
    tripCompleted: json.read<String>('trip_status') == 'completed',
    farePerPerson: json.readOrNull<int>('fare_per_person'),
    passengerCount: json.readOrNull<int>('passenger_count'),
    paymentStatus: _paymentStatusFromJson(json.read<String>('payment_status')),
    declaredAt: _dateTimeOrNull(json.readOrNull<String>('declared_at')),
  );
}

List<CostShare> costSharesFromJson(Object? value) =>
    asJsonMapList(value).map(costShareFromJson).toList();

/// Nilai tidak dikenal dianggap `unreported`, bukan error, agar status baru
/// yang ditambah server tanpa update aplikasi tidak langsung membuat crash.
PaymentStatus _paymentStatusFromJson(String value) => switch (value) {
  'awaiting_confirmation' => PaymentStatus.pendingConfirmation,
  'confirmed' => PaymentStatus.confirmed,
  _ => PaymentStatus.unreported,
};

DateTime? _dateTimeOrNull(String? value) =>
    value == null ? null : DateTime.parse(value).toLocal();
