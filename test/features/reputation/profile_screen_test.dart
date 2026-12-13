import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_profile_repository.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/views/profile_screen.dart';
import 'package:praktikum_mobile/features/reputation/widgets/expense_chart.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/app_fonts.dart';
import 'remote_reputation_test.dart' show apiWith, response, tripJson;

void main() {
  testWidgets('rentang inklusif, satu hari, dan reset pengeluaran', (
    tester,
  ) async {
    final now = DateTime.now();
    DateTime day(int d) => DateTime(now.year, now.month, d);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpenseChart(
            days: {
              day(5): (amount: 3000, missing: 0),
              day(6): (amount: 5000, missing: 0),
              day(7): (amount: 0, missing: 1),
              day(8): (amount: 7000, missing: 0),
            },
          ),
        ),
      ),
    );
    Future<void> choose(int start, int end) async {
      await tester.tap(find.text('Tanggal'));
      await tester.pumpAndSettle();
      for (final value in [start, end]) {
        await tester.tap(find.text('$value').hitTestable().first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Rp15.000'), findsOneWidget);
    await choose(5, 6);
    expect(find.text('Rp8.000'), findsOneWidget);
    await choose(7, 7);
    expect(find.text('Belum diatur'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Rp15.000'), findsOneWidget);
  });

  testWidgets(
    'profile loads real identity and recap, opens ratings, and exposes logout',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var logoutCount = 0;
      var recapLoads = 0;
      final api = apiWith((request) async {
        if (request.url.path.endsWith('/summary')) {
          recapLoads++;
          return response({
            'data': {
              'completed_trips': 2,
              'rated_trips': 1,
              'total_trip_fare': 10000,
              'confirmed_paid': null,
              'cost_summary_available': false,
            },
          });
        }
        if (request.url.path.endsWith('/trips')) {
          return response({
            'data': [
              {
                ...tripJson(),
                'driver': {'id': 5, 'name': 'Taris Rafivdean'},
                'origin': 'Jl. Khatib Sulaiman',
                'destination': 'Kampus Unand',
              },
              {
                ...tripJson(score: 5),
                'id': 13,
                'driver': {'id': 6, 'name': 'Rusdi'},
                'origin': 'Masjid Raya Sumatera Barat',
                'destination': 'Andalas University',
              },
            ],
          });
        }
        return response({
          'data': {
            'id': 3,
            'name': 'Duha',
            'email': 'duha@student.unand.ac.id',
          },
        });
      });
      await loadAppFonts();
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('profile-capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: Scaffold(
              body: ProfileScreen(
                repository: RemoteProfileRepository(api),
                ratingRepository: RemoteRatingRepository(api),
                onLogout: () async {
                  logoutCount++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Duha'), findsOneWidget);
      expect(find.text('Rp10.000'), findsNWidgets(2));
      expect(find.text('6 Des 2026'), findsNWidgets(2));
      expect(find.text('Pembayaran terkonfirmasi'), findsNothing);
      expect(find.text('Ulangi demo rating'), findsNothing);
      await expectLater(
        find.byKey(const ValueKey('profile-capture')),
        matchesGoldenFile('goldens/profile.png'),
      );
      await tester.ensureVisible(find.text('Lihat semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.text('Penilaian pengemudi'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(recapLoads, 2);
      await tester.ensureVisible(find.text('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      expect(logoutCount, 1);
      await tester.drag(find.byType(ListView), const Offset(0, 1000));
      await tester.pumpAndSettle();
      final loadsBeforeRefresh = recapLoads;
      await tester.drag(find.byType(ListView), const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(recapLoads, greaterThan(loadsBeforeRefresh));
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: ProfileScreen(
                repository: RemoteProfileRepository(api),
                ratingRepository: RemoteRatingRepository(api),
                onLogout: () async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Keluar'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
