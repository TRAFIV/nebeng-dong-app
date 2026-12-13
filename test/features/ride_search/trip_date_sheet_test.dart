import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/ride_search/data/local_ride_repository.dart';
import 'package:praktikum_mobile/features/ride_search/views/home_screen.dart';
import 'package:praktikum_mobile/features/ride_search/views/trip_date_sheet.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('id'),
  supportedLocales: const [Locale('id')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

void main() {
  // Jam tes: Selasa 24 November 2026, jadi bisa memilih sampai 1 Desember.
  testWidgets('Tanggal dipilih dari kalender, dibatasi 7 hari ke depan', (
    tester,
  ) async {
    final repository = LocalRideRepository(delay: Duration.zero);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      _app(HomeScreen(userName: 'Mikail', repository: repository)),
    );
    await tester.pumpAndSettle();

    Future<void> open(String current) async {
      await tester.ensureVisible(find.text(current));
      await tester.pumpAndSettle();
      await tester.tap(find.text(current));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsOneWidget);
    }

    await open('Hari ini');
    expect(find.text('November 2026'), findsOneWidget);
    // Kemarin tidak bisa dipilih: kalender tetap terbuka.
    await tester.tap(find.text('23'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(find.text('26'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsNothing);
    expect(find.text('Kam, 26 Nov'), findsOneWidget);

    // Batasnya melewati akhir bulan: 1 Desember bisa, 2 Desember tidak.
    await open('Kam, 26 Nov');
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Desember 2026'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('Sel, 1 Des'), findsOneWidget);

    // Ditutup tanpa memilih: tanggal tidak berubah.
    await open('Sel, 1 Des');
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Sel, 1 Des'), findsOneWidget);
  });

  testWidgets('Kalender muat di 320px dengan teks dua kali lipat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: TripDateSheet(
              selected: DateTime(2026, 11, 24),
              today: DateTime(2026, 11, 24),
              lastDate: DateTime(2026, 12, 1),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
