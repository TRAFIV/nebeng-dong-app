import 'package:flutter/services.dart';

/// Pilihan cepat jam berangkat, tiap 30 menit. Dengan toleransi pencarian
/// ±15 menit, deretan ini tidak menyisakan celah; jam lain bisa diketik.
const departureTimeGroups = <(String, int, int)>[
  ('Pagi', 6 * 60, 10 * 60 + 30),
  ('Siang', 11 * 60, 14 * 60 + 30),
  ('Sore', 15 * 60, 18 * 60 + 30),
  ('Malam', 19 * 60, 21 * 60 + 30),
];

/// Jam (menit-dalam-hari) dari [first] sampai [last] tiap 30 menit.
List<int> halfHours(int first, int last) => [
  for (var minute = first; minute <= last; minute += 30) minute,
];

/// Membaca jam yang diketik: "7", "07", "7.30", "07:30". `null` bila tidak sah.
int? parseTypedTime(String text) {
  final match = RegExp(r'^(\d{1,2})(?:[.:](\d{2}))?$').firstMatch(text.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2) ?? '0');
  if (hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

/// Menyisipkan titik saat mengetik: "0730" → "07.30", "730" → "7.30".
///
/// Angka pertama 0–2 berarti jam dua angka, 3–9 berarti jam satu angka. Titik
/// yang diketik sendiri dihormati, jadi "1.30" tetap setengah dua.
class DepartureTimeFormatter extends TextInputFormatter {
  const DepartureTimeFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(RegExp('[:,]'), '.');
    final deleting = newValue.text.length < oldValue.text.length;
    final dot = raw.indexOf('.');
    final String hour;
    final String minute;
    if (dot > 0 && dot <= 2) {
      hour = _digits(raw.substring(0, dot));
      minute = _digits(raw.substring(dot + 1));
    } else {
      final digits = _digits(raw);
      final hourLength = digits.isEmpty || '012'.contains(digits[0]) ? 2 : 1;
      hour = digits.length <= hourLength
          ? digits
          : digits.substring(0, hourLength);
      minute = digits.substring(hour.length);
    }
    final keepDot = minute.isNotEmpty || (dot > 0 && !deleting);
    final text =
        '$hour${keepDot ? '.' : ''}'
        '${minute.length > 2 ? minute.substring(0, 2) : minute}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');
}
