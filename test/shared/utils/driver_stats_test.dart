import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/shared/utils/driver_stats.dart';

void main() {
  test('Pengemudi baru tidak ditulis "0,0"', () {
    expect(formatDriverStats(4.8, 34), '4,8 · Udah 34x nebengin');
    expect(formatDriverStats(0, 0), 'Pengemudi baru');
    expect(formatDriverStats(0, 3), 'Belum dinilai · Udah 3x nebengin');
    expect(formatDriverRating(5), '5,0');
  });
}
