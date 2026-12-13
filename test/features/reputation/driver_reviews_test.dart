import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/features/reputation/views/driver_reviews_screen.dart';
import 'package:praktikum_mobile/features/ride_search/data/fixtures/demo_rides.dart';
import 'package:praktikum_mobile/shared/views/ride_detail_screen.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';

import 'remote_reputation_test.dart' show apiWith, response;

void main() {
  testWidgets('kartu pengemudi membuka ulasan latihan tanpa server', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: RideDetailScreen(ride: demoRides.first)),
    );
    final link = find.text('Lihat ulasan');
    await tester.ensureVisible(link);
    await tester.pump();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('Ulasan Pengemudi'), findsOneWidget);
    expect(find.text('4,5 / 5'), findsOneWidget);
    expect(find.text('Siti R.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(5));
    await tester.ensureVisible(find.text('A***'));
    await tester.pump();
    expect(find.bySemanticsLabel('4 dari 5 bintang'), findsOneWidget);
    expect(find.text('null'), findsNothing);
  });

  testWidgets('rating awal tidak dibuat menjadi ulasan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DriverReviewsScreen(driverId: 'duha', driverName: 'Duha'),
      ),
    );
    await tester.pump();
    expect(find.text('Belum ada ulasan'), findsOneWidget);
  });

  testWidgets('memuat, gagal, coba lagi dan melanjutkan halaman yang gagal', (
    tester,
  ) async {
    final pages = <int>[];
    final api = apiWith((request) async {
      expect(request.headers['Authorization'], 'Bearer session');
      expect(request.url.path, '/api/v1/drivers/42/ratings');
      final page = int.parse(request.url.queryParameters['page']!);
      pages.add(page);
      if (pages.length.isOdd) return response({'message': 'Gagal'}, 500);
      return response({
        'data': {
          'summary': {
            'average': 5,
            'total': 2,
            'distribution': {'1': 0, '2': 0, '3': 0, '4': 0, '5': 2},
          },
          'reviews': [
            {
              'reviewer_name': page == 1 ? 'Siti R.' : 'B***',
              'score': 5,
              'comment': page == 1 ? null : 'Ramah',
              'created_at': '2026-12-10',
            },
          ],
          'meta': {'current_page': page, 'last_page': 2, 'per_page': 1},
        },
      });
    });
    await tester.pumpWidget(
      ApiClientProvider(
        client: api,
        child: const MaterialApp(
          home: DriverReviewsScreen(driverId: '42', driverName: 'Taris'),
        ),
      ),
    );
    expect(find.byType(LoadingView), findsOneWidget);
    await tester.pump();
    expect(find.byType(ErrorView), findsOneWidget);
    Future<void> tap(String text) async {
      final button = find.text(text);
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('Coba Lagi');
    expect(find.text('5,0 / 5'), findsOneWidget);
    await tap('Muat lebih banyak');
    expect(find.text('Siti R.'), findsOneWidget);
    await tap('Coba Lagi');
    expect(pages, [1, 1, 2, 2]);
    expect(find.text('Ramah'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });
}
