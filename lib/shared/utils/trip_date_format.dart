const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Contoh: `DateTime(2026, 10, 13, 7, 30)` → "Sel, 13 Okt 2026 · 07.30".
/// Server hanya mengirim tanggal perjalanan; tanpa jam, jamnya tidak ditulis
/// (bukan "00.00").
String formatTripDate(DateTime date) {
  final day = _days[date.weekday - 1];
  final month = _months[date.month - 1];
  final text = '$day, ${date.day} $month ${date.year}';
  if (date.hour == 0 && date.minute == 0) return text;
  return '$text · ${_twoDigits(date.hour)}.${_twoDigits(date.minute)}';
}
