import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/di/booking_repository_scope.dart';
import 'package:praktikum_mobile/core/di/map_service_scope.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/views/ajukan_tebengan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/detail_pesanan_screen.dart';
import 'package:praktikum_mobile/features/booking/views/pesanan_saya_screen.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/map_test_support.dart';

void main() {
  const testRide = Ride(
    id: 'ride-taris-1',
    driverName: 'Taris Rafivdean',
    driverRating: 4.8,
    driverTripCount: 32,
    origin: 'Jl. Khatib Sulaiman',
    destination: 'Kampus Unand',
    schedule: 'Setiap hari',
    scheduleDays: {1, 2, 3, 4, 5, 6, 7},
    departureTime: '07.30',
    seatCapacity: 3,
    seatsAvailable: 2,
    farePerPerson: 10000,
  );

  Widget testApp({required Widget home, LocalBookingRepository? repository}) {
    final repo = repository ?? LocalBookingRepository(delay: Duration.zero);
    return MapServiceProvider(
      service: FakeMapService(),
      enableTiles: false,
      child: BookingRepositoryProvider(
        repository: repo,
        child: MaterialApp(
          theme: AppTheme.light,
          home: home,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }

  void setScreenSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('PesananSayaScreen', () {
    testWidgets(
      'menampilkan pesanan aktif, riwayat, tanpa FAB palsu, dan mendukung RefreshIndicator',
      (tester) async {
        setScreenSize(tester);
        final repo = LocalBookingRepository(delay: Duration.zero);

        await tester.pumpWidget(
          testApp(
            home: PesananSayaScreen(repository: repo),
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pesanan Saya'), findsOneWidget);
        expect(
          find.text('Pantau permintaan nebengmu di sini.'),
          findsOneWidget,
        );
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byType(RefreshIndicator), findsOneWidget);

        expect(find.text('Pesanan Aktif'), findsOneWidget);
        expect(find.text('Diterima'), findsOneWidget);
        expect(find.text('Menunggu'), findsOneWidget);
        expect(find.text('Duha Alul Bariq'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Riwayat Pesanan'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Riwayat Pesanan'), findsOneWidget);
        expect(find.text('Ditolak'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Dibatalkan'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Dibatalkan'), findsOneWidget);
        expect(find.text('M Shiddiq'), findsOneWidget);
      },
    );

    testWidgets('mengetuk kartu pesanan membuka detail pesanan', (
      tester,
    ) async {
      setScreenSize(tester);
      final repo = LocalBookingRepository(delay: Duration.zero);

      await tester.pumpWidget(
        testApp(
          home: PesananSayaScreen(repository: repo),
          repository: repo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Duha Alul Bariq'),
        80,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Duha Alul Bariq'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pesanan'), findsOneWidget);
      expect(find.text('Menunggu konfirmasi...'), findsOneWidget);
      // Waktu keputusan belum ada → tampil "-" bukan jam palsu.
      expect(find.text('-'), findsAtLeastNWidgets(1));
    });

    testWidgets('menampilkan EmptyView saat daftar pesanan kosong', (
      tester,
    ) async {
      setScreenSize(tester);
      final repo = LocalBookingRepository(
        delay: Duration.zero,
        initialBookings: const [],
      );

      await tester.pumpWidget(
        testApp(
          home: PesananSayaScreen(repository: repo),
          repository: repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada pesanan. Cari tebengan dulu, yuk!'),
        findsOneWidget,
      );
    });
  });

  group('AjukanTebenganScreen', () {
    testWidgets(
      'titik jemput kosong awalnya (tidak auto-fill) dan validasi bekerja',
      (tester) async {
        setScreenSize(tester);
        final repo = LocalBookingRepository(delay: Duration.zero);

        await tester.pumpWidget(
          testApp(
            home: AjukanTebenganScreen(ride: testRide, repository: repo),
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ajukan Tebengan'), findsOneWidget);
        expect(find.text('Gerbang Kompleks Veteran'), findsNothing);
        expect(find.text('Tanggal berangkat'), findsOneWidget);
        expect(find.text('Titik jemput'), findsOneWidget);
        expect(find.text('Peta'), findsOneWidget);
        expect(find.text('Catatan buat Taris Rafivdean'), findsOneWidget);

        await tester.tap(find.text('Kirim Permintaan!'));
        await tester.pumpAndSettle();

        expect(find.text('Titik jemput wajib diisi'), findsOneWidget);
      },
    );

    testWidgets('submit berhasil menutup layar dengan Navigator.pop', (
      tester,
    ) async {
      setScreenSize(tester);
      final repo = LocalBookingRepository(delay: Duration.zero);

      await tester.pumpWidget(
        MapServiceProvider(
          service: FakeMapService(),
          enableTiles: false,
          child: BookingRepositoryProvider(
            repository: repo,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(
                body: Center(child: Text('Halaman Sebelumnya')),
              ),
              onGenerateRoute: (settings) {
                if (settings.name == AppRoutes.ajukanTebengan) {
                  return MaterialPageRoute<Booking>(
                    builder: (_) =>
                        AjukanTebenganScreen(ride: testRide, repository: repo),
                    settings: settings,
                  );
                }
                return AppRoutes.onGenerateRoute(settings);
              },
              initialRoute: AppRoutes.ajukanTebengan,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'Halte Ulak Karang',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'depan pagar biru',
      );
      await tester.tap(find.text('Kirim Permintaan!'));
      await tester.pumpAndSettle();

      expect(find.text('Ajukan Tebengan'), findsNothing);
      expect(find.text('Halaman Sebelumnya'), findsOneWidget);
    });
  });

  group('DetailPesananScreen', () {
    testWidgets(
      'menampilkan status diterima dan alur pembatalan dengan bottom sheet',
      (tester) async {
        setScreenSize(tester);
        final repo = LocalBookingRepository(delay: Duration.zero);
        final booking = repo.getBookingById('booking-1')!;

        await tester.pumpWidget(
          testApp(
            home: DetailPesananScreen(booking: booking, repository: repo),
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Detail Pesanan'), findsOneWidget);
        expect(find.text('Yey, kamu dapet kursi!'), findsOneWidget);
        expect(find.text('Permintaan dikirim'), findsOneWidget);
        expect(find.text('Pesanan diterima'), findsOneWidget);

        await tester.tap(find.text('Batalkan Pesanan'));
        await tester.pumpAndSettle();

        expect(find.text('Yakin mau batalin pesanan ini?'), findsOneWidget);
        expect(find.text('Ya, Batalkan Pesanan'), findsOneWidget);

        await tester.tap(find.text('Ya, Batalkan Pesanan'));
        await tester.pumpAndSettle();

        expect(find.text('Pesanan dibatalkan'), findsAtLeastNWidgets(1));
        expect(find.text('Cariin Tebengan Lain!'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan tombol Lihat ongkos dan Nilai pengemudi hanya saat selesai dan ID tersedia',
      (tester) async {
        setScreenSize(tester);
        final repo = LocalBookingRepository(delay: Duration.zero);
        const completed = Booking(
          id: 'booking-done',
          rideId: 'ride-1',
          costShareId: '12',
          tripId: '15',
          driverName: 'Taris Rafivdean',
          driverRating: 4.8,
          driverTripCount: 32,
          schedule: 'Sab, 12 Des · 07.30',
          origin: 'Jl. Khatib Sulaiman',
          destination: 'Kampus Unand',
          pickupLocation: 'Halte Ulak Karang',
          status: BookingStatus.diterima,
          tripStatus: BookingTripStatus.completed,
          timeline: BookingTimeline(
            requestSentTime: '07.12',
            decisionTime: '07.15',
          ),
          updatedAtLabel: 'Diperbarui 09.00',
        );

        await tester.pumpWidget(
          testApp(
            home: DetailPesananScreen(booking: completed, repository: repo),
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lihat ongkos'), findsOneWidget);
        expect(find.text('Nilai pengemudi'), findsOneWidget);
        expect(find.text('Batalkan Pesanan'), findsNothing);
      },
    );
  });
}
