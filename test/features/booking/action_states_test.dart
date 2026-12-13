import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/di/rating_repository_scope.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_screen.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';
import 'package:praktikum_mobile/features/booking/data/booking_json.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/remote_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/ajukan_tebengan_view_model.dart';
import 'package:praktikum_mobile/features/booking/views/detail_pesanan_screen.dart';
import 'package:praktikum_mobile/features/ride_search/data/fixtures/demo_rides.dart';
import 'package:praktikum_mobile/main.dart';
import 'package:praktikum_mobile/shared/viewmodels/ride_detail_view_model.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

import '../../support/fake_push.dart';
import '../../support/map_test_support.dart';

/// Satu pesanan seperti yang dikirim server; tiap tes mengubah sebagian.
Map<String, Object?> bookingJson([Map<String, Object?> change = const {}]) => {
  'id': 21,
  'ride_id': 7,
  'cost_share_id': null,
  'trip_id': null,
  'rating_score': null,
  'driver': {
    'name': 'Taris Rafivdean',
    'rating': 4.8,
    'trip_count': 32,
    'vehicle_type': 'car',
  },
  'origin': 'Jalan Bypass',
  'destination': 'Gedung H',
  'trip_date': '2026-11-24',
  'departure_time': '07.30',
  'seats': 1,
  'fare_per_person': 5000,
  'pickup_location': 'Halte',
  'status': 'waiting',
  'trip_status': 'scheduled',
  'created_at': '2026-11-24T07:00:00+07:00',
  'updated_at': '2026-11-24T07:00:00+07:00',
  ...change,
};

const accepted = {'status': 'accepted'};
const finished = {
  'status': 'accepted',
  'trip_status': 'completed',
  'cost_share_id': 5,
  'trip_id': 9,
};

/// Server tiruan yang isinya bisa diganti di tengah tes.
class FakeServer {
  Map<String, Object?> booking = bookingJson();
  int bookingFetches = 0;
  String? ratedTrip;
  static const user = {
    'id': 1,
    'name': 'Mikail',
    'email': 'mikail@student.unand.ac.id',
    'role': 'passenger',
  };

  late final api = ApiClient(
    baseUrl: Uri.parse('https://server.test/api/v1'),
    tokenStore: MemoryTokenStore('token'),
    client: MockClient((request) async {
      Object data = <Object>[];
      if (request.url.path.endsWith('/bookings')) {
        bookingFetches++;
        data = [booking];
      } else if (request.url.path.endsWith('/rating')) {
        ratedTrip = request.url.path;
        data = {
          'id': 9,
          'passenger_id': 1,
          'ride_id': 7,
          'driver': {'id': 5, 'name': 'Taris Rafivdean'},
          'trip_date': '2026-11-24',
          'origin': 'Jalan Bypass',
          'destination': 'Gedung H',
          'fare': 5000,
          'status': 'completed',
          'completed_at': '2026-11-24T09:00:00+07:00',
          'rating': {'score': 5, 'comment': ''},
        };
      } else if (request.url.path.endsWith('/auth/login')) {
        data = {'token': 'token', 'user': user};
      } else if (request.url.path.endsWith('/me')) {
        data = user;
      }
      return http.Response.bytes(
        utf8.encode(jsonEncode({'data': data})),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
}

void at(int hour, int minute) =>
    AppClock.now = () => DateTime(2026, 11, 24, hour, minute);

void main() {
  final original = AppClock.now;
  tearDown(() => AppClock.now = original);

  test('Pesanan diterima bisa dibatalkan hanya sebelum berangkat', () {
    at(7, 29);
    expect(bookingFromJson(bookingJson(accepted)).canCancel, isTrue);
    at(7, 30);
    final departed = bookingFromJson(bookingJson(accepted));
    expect(departed.canCancel, isFalse);
    expect(departed.isOnTheWay, isTrue);
    // Yang belum dijawab admin tetap boleh ditarik kapan pun.
    expect(bookingFromJson(bookingJson()).canCancel, isTrue);
  });

  test('Menilai hanya sekali, setelah selesai', () {
    expect(bookingFromJson(bookingJson(accepted)).canRateDriver, isFalse);
    expect(bookingFromJson(bookingJson(finished)).canRateDriver, isTrue);
    final rated = bookingFromJson(
      bookingJson({...finished, 'rating_score': 4}),
    );
    expect(rated.canRateDriver, isFalse);
    expect(rated.ratingScore, 4);
    expect(rated.canViewCost, isTrue);
  });

  Future<FakeServer> openDetail(
    WidgetTester tester,
    Map<String, Object?> listed, {
    Map<String, Object?>? now,
  }) async {
    final server = FakeServer()..booking = bookingJson(now ?? listed);
    final repository = RemoteBookingRepository(server.api);
    addTearDown(repository.dispose);
    await pumpTestWidget(
      tester,
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        home: DetailPesananScreen(
          booking: bookingFromJson(bookingJson(listed)),
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return server;
  }

  testWidgets('Sudah dinilai: tombol nilai diganti keterangan', (tester) async {
    await openDetail(tester, finished);
    expect(find.text('Nilai pengemudi'), findsOneWidget);

    await openDetail(tester, {...finished, 'rating_score': 4});
    expect(find.text('Nilai pengemudi'), findsNothing);
    expect(find.text('Sudah kamu nilai 4/5'), findsOneWidget);
    expect(find.text('Lihat ongkos'), findsOneWidget);
  });

  testWidgets('Nilai pengemudi langsung membuka form bintang', (tester) async {
    final server = FakeServer()..booking = bookingJson(finished);
    final bookings = RemoteBookingRepository(server.api);
    final ratings = RemoteRatingRepository(server.api);
    addTearDown(bookings.dispose);
    await pumpTestWidget(
      tester,
      RatingRepositoryScope(
        repository: ratings,
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          home: DetailPesananScreen(
            booking: bookingFromJson(bookingJson(finished)),
            repository: bookings,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nilai pengemudi'));
    await tester.pumpAndSettle();
    expect(find.byType(RatingScreen), findsOneWidget);
    expect(find.text('Kasih bintang buat Taris'), findsOneWidget);

    // Server mencatat nilainya, lalu tombolnya hilang saat kembali.
    server.booking = bookingJson({...finished, 'rating_score': 5});
    await tester.tap(find.byKey(const ValueKey('star-5')));
    await tester.tap(find.text('Kirim penilaian'));
    await tester.pumpAndSettle();
    expect(server.ratedTrip, '/api/v1/trips/9/rating');
    expect(find.text('Penilaian 5/5 tersimpan. Makasih!'), findsOneWidget);
    expect(find.text('Nilai pengemudi'), findsNothing);
    expect(find.text('Sudah kamu nilai 5/5'), findsOneWidget);
  });

  testWidgets('Pesanan dan Ongkos kosong menawarkan Cari tebengan', (
    tester,
  ) async {
    final repository = LocalBookingRepository(
      initialBookings: [],
      delay: Duration.zero,
    );
    addTearDown(repository.dispose);
    await pumpTestWidget(tester, NebengDongApp(bookingRepository: repository));
    await tester.tap(find.text('Masuk cepat (Dev)'));
    await tester.pumpAndSettle();
    NavigationBar bar() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pesanan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 1);
    await tester.tap(find.text('Cari tebengan'));
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 0);
  });

  testWidgets('Sedang jalan: tidak ada tombol yang bisa salah ditekan', (
    tester,
  ) async {
    at(8, 0);
    await openDetail(tester, accepted);
    expect(find.text('Batalkan Pesanan'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('sudah berangkat'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('sudah berangkat'), findsOneWidget);
  });

  testWidgets(
    'Detail memakai status terbaru, bukan status saat daftar dimuat',
    (tester) async {
      // Daftar masih "Menunggu", tetapi admin sudah menolak.
      final server = await openDetail(
        tester,
        const {},
        now: {'status': 'rejected'},
      );
      expect(find.text('Batalkan Pesanan'), findsNothing);
      expect(find.text('Cariin Tebengan Lain!'), findsOneWidget);

      // Berubah lagi selagi layar terbuka: tarik untuk memuat ulang.
      server.booking = bookingJson(finished);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Nilai pengemudi'), findsOneWidget);
    },
  );

  test('Info Tebengan mengenali sudah dipesan dan sudah berangkat', () async {
    final ride = demoRides.first; // 07.30
    final today = DateTime(2026, 11, 24);
    final repository = LocalBookingRepository(
      initialBookings: [],
      delay: Duration.zero,
    );
    addTearDown(repository.dispose);
    final viewModel = RideDetailViewModel(
      ride: ride,
      tripDate: today,
      bookings: repository,
    );
    addTearDown(viewModel.dispose);
    expect(viewModel.canRequest, isTrue);

    await repository.createBooking(
      ride: ride,
      tripDate: today,
      pickupLocation: 'Halte',
    );
    expect(viewModel.canRequest, isFalse);
    expect(viewModel.buttonLabel, 'Lihat Pesananmu');

    // Tanggal lain dengan tebengan yang sama tetap boleh.
    final tomorrow = RideDetailViewModel(
      ride: ride,
      tripDate: DateTime(2026, 11, 25),
      bookings: repository,
    );
    addTearDown(tomorrow.dispose);
    expect(tomorrow.canRequest, isTrue);

    await repository.cancelBooking(repository.bookings.single.id);
    expect(viewModel.canRequest, isTrue);
    at(7, 31);
    expect(viewModel.canRequest, isFalse);
    expect(viewModel.buttonLabel, 'Udah Berangkat');
    expect(tomorrow.canRequest, isTrue);
  });

  test('Ajukan Tebengan menutup tanggal yang tidak bisa dipesan', () async {
    final ride = demoRides.first;
    final repository = LocalBookingRepository(
      initialBookings: [],
      delay: Duration.zero,
    );
    addTearDown(repository.dispose);
    await repository.createBooking(
      ride: ride,
      tripDate: DateTime(2026, 11, 25),
      pickupLocation: 'Halte',
    );
    at(9, 0);
    final viewModel = AjukanTebenganViewModel(
      ride: ride,
      repository: repository,
    );
    addTearDown(viewModel.dispose);

    // Hari ini sudah berangkat, besok sudah dipesan, jadi lusa yang terpilih.
    expect(viewModel.availableDates.first, DateTime(2026, 11, 25));
    expect(viewModel.isBooked(DateTime(2026, 11, 25)), isTrue);
    expect(viewModel.selectedDate, DateTime(2026, 11, 26));
    expect(viewModel.canSubmit, isTrue);

    viewModel.selectDate(DateTime(2026, 11, 25));
    expect(viewModel.canSubmit, isFalse);
    expect(await viewModel.submitBooking(pickup: 'Halte'), isNull);
    expect(repository.bookings, hasLength(1));
  });

  testWidgets('Notifikasi masuk dan kembali ke aplikasi memuat ulang pesanan', (
    tester,
  ) async {
    // Sinkronisasi berjalan tanpa animasi, jadi pumpAndSettle tidak menunggunya.
    Future<void> settleQuietly() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    FlutterSecureStorage.setMockInitialValues({});
    final server = FakeServer();
    final push = FakePushClient();
    await pumpTestWidget(
      tester,
      NebengDongApp(
        apiClient: server.api,
        pushClient: push,
        deviceRepository: FakeDeviceRepository(),
      ),
    );
    await tester.pumpAndSettle();
    // Dengan server, tombol dev tidak tampil bila akunnya tidak diisi.
    expect(find.text('Masuk cepat (Dev)'), findsNothing);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'siti@student.unand.ac.id',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'rahasia123');
    await tester.tap(find.text('Gas Masuk!'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pesanan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Menunggu'), findsWidgets);

    server.booking = bookingJson(accepted);
    push.receive(const PushMessage(type: 'booking', id: 21));
    await settleQuietly();
    expect(find.text('Diterima'), findsWidgets);

    final before = server.bookingFetches;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleQuietly();
    expect(server.bookingFetches, greaterThan(before));
  });

  test('Keluar menghapus pesanan akun lama dari memori', () async {
    final server = FakeServer();
    final repository = RemoteBookingRepository(server.api);
    addTearDown(repository.dispose);
    await repository.fetchBookings();
    expect(repository.bookings, hasLength(1));
    repository.clear();
    expect(repository.bookings, isEmpty);
  });
}
