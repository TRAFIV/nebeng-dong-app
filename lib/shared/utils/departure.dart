import 'package:praktikum_mobile/core/app_clock.dart';

/// Waktu cabut pada [date] dari jam rute "07.30"; `null` bila tidak terbaca.
DateTime? departureAt(DateTime date, String departureTime) {
  final match = RegExp(r'^(\d{1,2})[.:](\d{2})$')
      .firstMatch(departureTime.trim());
  if (match == null) return null;
  return DateTime(
    date.year,
    date.month,
    date.day,
    int.parse(match[1]!),
    int.parse(match[2]!),
  );
}

/// True bila tebengan [date] jam [departureTime] sudah berangkat. Aturannya
/// sama dengan server, sehingga tombol mati sebelum server sempat menolak.
bool hasDeparted(DateTime? date, String departureTime) {
  if (date == null) return false;
  final departure = departureAt(date, departureTime);
  return departure != null && !departure.isAfter(AppClock.now());
}
