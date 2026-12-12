import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/ride_search/data/local_ride_repository.dart';
import 'package:praktikum_mobile/features/ride_search/utils/departure_time_input.dart';
import 'package:praktikum_mobile/features/ride_search/views/departure_time_sheet.dart';
import 'package:praktikum_mobile/features/ride_search/views/home_screen.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

/// Mengetik satu per satu seperti di HP, lewat formatter yang sama.
String typeKeys(String keys, {String from = ''}) {
  var value = TextEditingValue(text: from);
  for (final key in keys.split('')) {
    value = const DepartureTimeFormatter().formatEditUpdate(
      value,
      TextEditingValue(text: value.text + key),
    );
  }
  return value.text;
}

void main() {
  test('Titik disisipkan sendiri saat mengetik jam', () {
    expect(typeKeys('0730'), '07.30');
    expect(typeKeys('730'), '7.30');
    expect(typeKeys('2115'), '21.15');
    // Titik yang diketik sendiri dihormati; titik dua diterima juga.
    expect(typeKeys('1.30'), '1.30');
    expect(typeKeys('07:45'), '07.45');
    // Kelebihan angka diabaikan.
    expect(typeKeys('07305'), '07.30');
  });

  test('Menghapus angka tidak meninggalkan titik yang macet', () {
    final value = const DepartureTimeFormatter().formatEditUpdate(
      const TextEditingValue(text: '07.3'),
      const TextEditingValue(text: '07.'),
    );
    expect(value.text, '07');
  });

  test('Jam yang diketik dibaca, yang tidak sah ditolak', () {
    expect(parseTypedTime('7'), 7 * 60);
    expect(parseTypedTime('07.30'), 7 * 60 + 30);
    expect(parseTypedTime('0:05'), 5);
    for (final wrong in ['', '24.00', '07.60', '7.3', 'pagi']) {
      expect(parseTypedTime(wrong), isNull, reason: wrong);
    }
  });

  test('Pilihan cepat tiap 30 menit, tanpa celah untuk ±15 menit', () {
    final all = [
      for (final (_, first, last) in departureTimeGroups)
        ...halfHours(first, last),
    ];
    expect(all.first, 6 * 60);
    expect(all.last, 21 * 60 + 30);
    for (var i = 1; i < all.length; i++) {
      expect(all[i] - all[i - 1], 30);
    }
  });

  testWidgets('Jam bisa diketuk, diketik, atau dikembalikan ke semua jam', (
    tester,
  ) async {
    final repository = LocalRideRepository(delay: Duration.zero);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(userName: 'Mikail', repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> open(String current) async {
      await tester.ensureVisible(find.text(current).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(current).first);
      await tester.pumpAndSettle();
      expect(find.byType(DepartureTimeSheet), findsOneWidget);
      expect(find.byType(TimePickerDialog), findsNothing);
    }

    // Ketuk dari daftar: langsung terpilih.
    await open('Semua jam');
    await tester.tap(find.text('08.30'));
    await tester.pumpAndSettle();
    expect(find.byType(DepartureTimeSheet), findsNothing);
    expect(find.text('08.30'), findsOneWidget);

    // Ketik jam yang tidak ada di daftar; yang salah diberi tahu dulu.
    await open('08.30');
    await tester.enterText(find.byType(TextFormField), '2560');
    await tester.tap(find.text('Pakai jam ini'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tulis jam 00.00 sampai 23.59, misalnya 07.30.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField), '2115');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('21.15'), findsOneWidget);

    // Kembali ke semua jam, lalu tutup tanpa memilih tidak mengubah apa pun.
    await open('21.15');
    await tester.tap(find.text('Semua jam'));
    await tester.pumpAndSettle();
    expect(find.text('Semua jam'), findsOneWidget);
    await open('Semua jam');
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Semua jam'), findsOneWidget);
  });

  testWidgets('Lembar jam muat di 320px dengan teks dua kali lipat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(body: DepartureTimeSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
