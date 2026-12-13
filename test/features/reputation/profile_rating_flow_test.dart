import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/features/reputation/data/local_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/data/profile_repository.dart';
import 'package:praktikum_mobile/features/reputation/views/profile_screen.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import 'rating_workflow_test.dart' show TestStorage;

void main() {
  testWidgets(
    'named driver card opens rating and refreshes local statistics on return',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = LocalRatingRepository(TestStorage(), delay: Duration.zero);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ProfileScreen(
              repository: const LocalProfileRepository(),
              ratingRepository: repo,
              onLogout: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('NEBENG DONG'), findsNothing);
      expect(find.text('TEMAN SEPERJALANAN'), findsNothing);
      expect(find.text('Statistik'), findsOneWidget);
      expect(find.text('Rp10.000'), findsOneWidget);
      expect(find.text('Rp5.000'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('0').first, findsOneWidget);
      final card = find.byKey(const ValueKey('profile-trip-trip-30sep'));
      await tester.scrollUntilVisible(
        card,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      final second = find.text('Mikail Samyth');
      final before = tester.getCenter(second).dx;
      await tester.drag(card, const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(tester.getCenter(second).dx, lessThan(before));
      await tester.drag(second, const Offset(220, 0));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: card, matching: find.text('Taris Rafivdean')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nilai Pengemudi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('star-4')),
        150,
      );
      await tester.tap(find.byKey(const ValueKey('star-4')));
      await tester.tap(find.text('Kirim penilaian'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Nilai Pengemudi'), findsNothing);
      await tester.scrollUntilVisible(
        card,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(of: card, matching: find.text('4/5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Sudah dinilai')),
        findsOneWidget,
      );
      await tester.drag(find.byType(ListView), const Offset(0, 1200));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
