import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/core/di/cost_repository_scope.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/remote_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';
import 'package:praktikum_mobile/features/costs/viewmodels/cost_share_view_model.dart';

/// Contoh satu ongkos sesuai `docs/api/kontrak-api.md` bagian Ongkos.
const costShareJson = {
  'id': 12,
  'booking_id': null,
  'ride_id': 7,
  'driver_name': 'Taris Rafivdean',
  'origin': 'Jl. Khatib Sulaiman',
  'destination': 'Kampus Unand Limau Manis',
  'trip_date': '2026-11-20',
  'trip_status': 'completed',
  'fare_per_person': 5000,
  'passenger_count': 3,
  'payment_status': 'awaiting_confirmation',
  'declared_at': '2026-11-20T09:10:00+07:00',
  'confirmed_at': null,
};

http.Response jsonOk(Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

ApiClient apiReturning(http.Response response) {
  final api = ApiClient(
    baseUrl: Uri.parse('https://server.test/api/v1'),
    tokenStore: MemoryTokenStore(),
    client: MockClient((_) async => response),
  );
  addTearDown(api.close);
  return api;
}

void main() {
  test('GET /cost-shares dibaca menjadi CostShare lengkap', () async {
    final repository = RemoteCostRepository(
      apiReturning(
        jsonOk({
          'data': [costShareJson],
        }),
      ),
    );

    final shares = await repository.fetchCostShares();

    expect(repository.isSimulation, isFalse);
    expect(repository.costShares, same(shares));
    final share = shares.single;
    expect(share.id, '12');
    expect(share.bookingId, ''); // belum tersambung ke Modul 2
    expect(share.rideId, '7');
    expect(share.driverName, 'Taris Rafivdean');
    expect(share.origin, 'Jl. Khatib Sulaiman');
    expect(share.destination, 'Kampus Unand Limau Manis');
    expect(share.tripCompleted, isTrue);
    expect(share.farePerPerson, 5000);
    expect(share.passengerCount, 3);
    expect(share.totalFare, 15000);
    expect(share.paymentStatus, PaymentStatus.pendingConfirmation);
    expect(share.declaredAt, isNotNull);
  });

  test('fare_per_person null tetap "belum diatur", bukan error', () async {
    final unset = Map<String, Object?>.of(costShareJson)
      ..['fare_per_person'] = null
      ..['payment_status'] = 'unreported'
      ..['declared_at'] = null;
    final repository = RemoteCostRepository(
      apiReturning(
        jsonOk({
          'data': [unset],
        }),
      ),
    );

    final share = (await repository.fetchCostShares()).single;

    expect(share.isFareSet, isFalse);
    expect(share.farePerPerson, isNull);
    expect(share.paymentStatus, PaymentStatus.unreported);
  });

  test('Kolom wajib hilang menjadi invalidResponse, bukan crash', () async {
    final broken = Map<String, Object?>.of(costShareJson)
      ..remove('driver_name');
    final repository = RemoteCostRepository(
      apiReturning(
        jsonOk({
          'data': [broken],
        }),
      ),
    );

    expect(
      repository.fetchCostShares(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.invalidResponse,
        ),
      ),
    );
  });

  test('declarePayment memperbarui share yang sesuai di daftar', () async {
    final updated = Map<String, Object?>.of(costShareJson)
      ..['payment_status'] = 'awaiting_confirmation';
    final repository = RemoteCostRepository(
      apiReturning(jsonOk({'data': updated})),
    );

    final share = await repository.declarePayment('12');

    expect(share.paymentStatus, PaymentStatus.pendingConfirmation);
  });

  test('declarePayment ditolak server menjadi ApiException conflict', () async {
    final repository = RemoteCostRepository(
      apiReturning(
        http.Response(
          jsonEncode({'message': 'Pembayaran ini udah terkonfirmasi.'}),
          409,
        ),
      ),
    );

    expect(
      repository.declarePayment('12'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.conflict)
            .having(
              (e) => e.message,
              'message',
              'Pembayaran ini udah terkonfirmasi.',
            ),
      ),
    );
  });

  testWidgets('Provider memakai server bila ada ApiClient, lokal bila tidak', (
    tester,
  ) async {
    Future<CostRepository> resolve(ApiClient? client) async {
      late CostRepository found;
      await tester.pumpWidget(
        ApiClientProvider(
          client: client,
          tokenStore: MemoryTokenStore(),
          child: CostRepositoryProvider(
            child: Builder(
              builder: (context) {
                found = CostRepositoryScope.maybeOf(context)!;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return found;
    }

    expect(
      await resolve(apiReturning(http.Response('[]', 200))),
      isA<RemoteCostRepository>(),
    );
    await tester.pumpWidget(const SizedBox());
    // Tanpa API_BASE_URL (seperti saat tes), aplikasi tetap memakai data latihan.
    expect(await resolve(null), isA<LocalCostRepository>());
  });

  group('Rincian dibuka langsung dari pesanan', () {
    test('memuat data sendiri walau tab Ongkos belum pernah dibuka', () async {
      final viewModel = CostShareViewModel(
        repository: RemoteCostRepository(
          apiReturning(
            jsonOk({
              'data': [costShareJson],
            }),
          ),
        ),
        costShareId: '12',
      );
      addTearDown(viewModel.dispose);
      expect(viewModel.share, isNull);

      final loading = viewModel.load();
      expect(viewModel.isLoading, isTrue);
      await loading;

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.share?.driverName, 'Taris Rafivdean');
      expect(viewModel.loadError, isNull);
    });

    test('gagal memuat memberi pesan, bukan "nggak ketemu"', () async {
      final viewModel = CostShareViewModel(
        repository: RemoteCostRepository(
          apiReturning(http.Response('{"message":"rusak"}', 500)),
        ),
        costShareId: '12',
      );
      addTearDown(viewModel.dispose);

      await viewModel.load();

      expect(viewModel.loadError, isNotEmpty);
    });
  });
}
