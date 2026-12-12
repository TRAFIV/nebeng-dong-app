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
      expect(find.text('2'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      final card = find.byKey(const ValueKey('profile-trip-trip-30sep'));
      await tester.scrollUntilVisible(card, 150);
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
      await tester.scrollUntilVisible(card, 150);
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
