import 'package:praktikum_mobile/shared/utils/rupiah_format.dart';

/// "350 m", "3,2 km", "12.480 km".
String formatDistance(double meters) {
  if (meters < 1000) return '${(meters / 10).round() * 10} m';
  final km = meters / 1000;
  if (km < 100) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  return '${formatThousands(km.round())} km';
}
