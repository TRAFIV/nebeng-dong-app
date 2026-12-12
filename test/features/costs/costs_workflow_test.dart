import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/di/cost_repository_scope.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';
import 'package:praktikum_mobile/features/costs/views/cost_history_screen.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

Future<LocalCostRepository> pumpCosts(
  WidgetTester tester, {
  bool simulateError = false,
}) async {
  // Layar tinggi supaya semua kartu ListView ikut dibangun.
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = LocalCostRepository(
    delay: Duration.zero,
    clock: () => DateTime(2026, 10, 18, 11, 0),
  );
  await tester.pumpWidget(
    CostRepositoryProvider(
      repository: repository,
      child: MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        onUnknownRoute: AppRoutes.onUnknownRoute,
        home: CostHistoryScreen(simulateError: simulateError),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('Ongkos lists history and upcoming trips as practice data', (
    tester,
  ) async {
    await pumpCosts(tester);

    expect(find.text('Ongkos'), findsOneWidget);
    expect(find.text('Perjalanan berikutnya'), findsOneWidget);
    expect(find.text('Riwayat ongkos'), findsOneWidget);
    expect(find.text('Estimasi'), findsOneWidget);
    expect(find.text('Belum diatur'), findsWidgets);
    expect(find.text('Rp0'), findsNothing);
  });

  testWidgets('Error state retries into the list', (tester) async {
    await pumpCosts(tester, simulateError: true);
    expect(
      find.text('Gagal memuat ongkos. Periksa koneksi internet.'),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets(
    'Workflow: Riwayat → Rincian Ongkos (gabung status) → Sudah Bayar → menunggu konfirmasi',
    (tester) async {
      final repository = await pumpCosts(tester);
      // cost-1 dan cost-4 belum bayar, cost-2 menunggu, cost-3 lunas.
      final unpaid = find.widgetWithText(StatusBadge, 'Belum bayar');
      expect(unpaid, findsNWidgets(2));
      expect(
        find.widgetWithText(StatusBadge, 'Menunggu konfirmasi'),
        findsOneWidget,
      );

      // Riwayat: buka perjalanan terbaru yang belum lunas (cost-1).
      await tester.tap(unpaid.first);
      await tester.pumpAndSettle();

      // Rincian Ongkos: rute, ongkos final dan status pembayaran satu layar.
      expect(find.text('Rincian Ongkos'), findsOneWidget);
      expect(find.text('Rp5.000'), findsOneWidget);
      // Bagian penumpang paling menonjol; total hanya keterangan.
      expect(find.text('Yang kamu bayar'), findsOneWidget);
      expect(
        find.text('Satu rombongan: total Rp15.000 untuk 3 penumpang.'),
        findsOneWidget,
      );
      expect(find.text('Konfirmasi dua arah'), findsOneWidget);

      // Batal di dialog tidak mengubah apa pun.
      await tester.tap(find.text('Udah Bayar!'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Belum'));
      await tester.pumpAndSettle();
      expect(
        repository.costShares.firstWhere((s) => s.id == 'cost-1').paymentStatus,
        PaymentStatus.unreported,
      );

      // Konfirmasi deklarasi.
      await tester.tap(find.text('Udah Bayar!'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iya, Udah'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sip! Pembayaranmu dilaporin, tunggu konfirmasi ya.'),
        findsOneWidget,
      );
      expect(find.text('Udah Bayar!'), findsNothing);
      expect(find.textContaining('Laporanmu udah masuk'), findsOneWidget);
      expect(
        repository.costShares.firstWhere((s) => s.id == 'cost-1').paymentStatus,
        PaymentStatus.pendingConfirmation,
      );

      // Kembali: Riwayat ikut diperbarui dari repository sesi.
      await tester.pageBack();
      await tester.pumpAndSettle();
      // cost-1 dan cost-2 kini menunggu konfirmasi, cost-4 tetap belum bayar.
      expect(
        find.widgetWithText(StatusBadge, 'Menunggu konfirmasi'),
        findsNWidgets(2),
      );
      expect(find.widgetWithText(StatusBadge, 'Belum bayar'), findsOneWidget);
      expect(find.widgetWithText(StatusBadge, 'Lunas'), findsOneWidget);
    },
  );

  testWidgets('Upcoming trip shows an estimate and cannot be declared yet', (
    tester,
  ) async {
    await pumpCosts(tester);

    await tester.tap(find.text('Estimasi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Lapor bayar bisa setelah perjalanan selesai, ya.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Udah Bayar!'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('Cost detail route rejects missing id', (tester) async {
    expect(
      AppRoutes.onGenerateRoute(RouteSettings(name: AppRoutes.costDetail)),
      isNull,
    );
    expect(
      AppRoutes.onGenerateRoute(
        RouteSettings(name: AppRoutes.costDetail, arguments: 'cost-1'),
      ),
      isNotNull,
    );
  });
}
