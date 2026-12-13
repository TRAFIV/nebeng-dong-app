import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/ride_search/data/local_ride_repository.dart';
import 'package:praktikum_mobile/features/ride_search/utils/departure_time_input.dart';
import 'package:praktikum_mobile/features/ride_search/views/departure_time_sheet.dart';
import 'package:praktikum_mobile/features/ride_search/views/home_screen.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

/// Mengetik satu per satu seperti di HP, lewat formatter kotaknya.
String typeKeys(String keys, {required int max, String from = ''}) {
  var value = TextEditingValue(text: from);
  for (final key in keys.split('')) {
    value = ClockDigitsFormatter(max)
        .formatEditUpdate(value, TextEditingValue(text: value.text + key));
  }
  return value.text;
}

void main() {
  test('Kotak jam melengkapi nol sendiri', () {
    // 3–9 tidak mungkin jadi puluhan jam; 0–2 menunggu angka kedua.
    expect(typeKeys('7', max: 23), '07');
    expect(typeKeys('1', max: 23), '1');
    expect(typeKeys('1.', max: 23), '01');
    expect(typeKeys('13', max: 23), '13');
    expect(typeKeys('3', max: 59), '3');
    expect(typeKeys('30', max: 59), '30');
    expect(typeKeys('8', max: 59), '08');
    expect(typeKeys('.', max: 23), '');
    // Kotak yang sudah penuh diketik lagi: mulai dari angka baru.
    expect(typeKeys('1', max: 23, from: '07'), '1');
    expect(typeKeys('9', max: 23, from: '25'), '09');
  });

  test('Menghapus angka tidak menambah nol lagi', () {
    final value = const ClockDigitsFormatter(23).formatEditUpdate(
      const TextEditingValue(text: '18'),
      const TextEditingValue(text: '1'),
    );
    expect(value.text, '1');
    final rest = const ClockDigitsFormatter(59).formatEditUpdate(
      const TextEditingValue(text: '85'),
      const TextEditingValue(text: '8'),
    );
    expect(rest.text, '8');
  });

  test('Isi dua kotak dibaca sebagai jam, yang tidak ada ditolak', () {
    expect(clockMinuteOfDay('07', '30'), 7 * 60 + 30);
    expect(clockMinuteOfDay('07', ''), 7 * 60);
    expect(clockMinuteOfDay('00', '05'), 5);
    expect(clockMinuteOfDay('', '30'), isNull);
    expect(clockMinuteOfDay('24', '00'), isNull);
    expect(clockMinuteOfDay('07', '60'), isNull);
    expect(clockError('25', ''), contains('00 sampai 23'));
    expect(clockError('07', '75'), contains('00 sampai 59'));
    expect(clockError('23', '59'), isNull);
    expect(clockError('', ''), isNull);
  });

  testWidgets('Jam diketik di kotak digital, tanpa daftar pagi/siang/sore', (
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
    }

    final boxes = find.descendant(
      of: find.byType(DepartureTimeSheet),
      matching: find.byType(TextField),
    );
    TextField box(int index) => tester.widget<TextField>(boxes.at(index));

    /// Mengetik ke kotak yang sedang aktif, satu angka tiap kali.
    Future<void> type(String keys) async {
      for (final key in keys.split('')) {
        final active = box(box(0).focusNode!.hasFocus ? 0 : 1);
        tester.testTextInput.updateEditingValue(
          TextEditingValue(text: active.controller!.text + key),
        );
        await tester.pumpAndSettle();
      }
    }

    FilledButton useButton(String label) =>
        tester.widget(find.widgetWithText(FilledButton, label));

    // Langsung siap diketik di kotak jam; tidak ada daftar jam.
    await open('Semua jam');
    expect(boxes, findsNWidgets(2));
    expect(find.text('Pagi'), findsNothing);
    expect(find.text('08.30'), findsNothing);
    expect(box(0).focusNode!.hasFocus, isTrue);
    expect(useButton('Pakai jam ini').onPressed, isNull);

    // "845": 08 lalu pindah sendiri ke menit.
    await type('8');
    expect(box(1).focusNode!.hasFocus, isTrue);
    expect(useButton('Pakai jam 08.00').onPressed, isNotNull);
    await type('45');
    await tester.tap(find.text('Pakai jam 08.45'));
    await tester.pumpAndSettle();
    expect(find.byType(DepartureTimeSheet), findsNothing);
    expect(find.text('08.45'), findsOneWidget);

    // Jam yang tidak ada: diberi tahu dan tombolnya mati, tidak pindah kotak.
    await open('08.45');
    expect(useButton('Pakai jam 08.45').onPressed, isNotNull);
    await type('25');
    expect(find.text('Jamnya dari 00 sampai 23, ya.'), findsOneWidget);
    expect(useButton('Pakai jam ini').onPressed, isNull);
    expect(box(0).focusNode!.hasFocus, isTrue);

    // Diketik ulang tanpa menghapus, lalu selesai dari keyboard.
    await type('2115');
    expect(find.text('Jamnya dari 00 sampai 23, ya.'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('21.15'), findsOneWidget);

    // Ganti menitnya saja; jam yang tidak disentuh tetap.
    await open('21.15');
    await tester.tap(boxes.at(1));
    await tester.pumpAndSettle();
    expect(box(0).controller!.text, '21');
    await type('45');
    await tester.tap(find.text('Pakai jam 21.45'));
    await tester.pumpAndSettle();

    // Kembali ke semua jam, lalu tutup tanpa memilih tidak mengubah apa pun.
    await open('21.45');
    await tester.tap(find.text('Semua jam'));
    await tester.pumpAndSettle();
    expect(find.text('Semua jam'), findsOneWidget);
    await open('Semua jam');
    await type('9');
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
          child: Scaffold(body: DepartureTimeSheet(selected: 1425)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
