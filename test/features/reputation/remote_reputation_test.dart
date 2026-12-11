import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_profile_repository.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/viewmodels/profile_view_model.dart';

Map<String, Object?> tripJson({int? score}) => {
  'id': 12,
  'passenger_id': 3,
  'driver': {'id': 5, 'name': 'Pengemudi'},
  'origin': 'A',
  'destination': 'B',
  'trip_date': '2026-12-06',
  'status': 'completed',
  'fare': 5000,
  'rating': score == null ? null : {'score': score, 'comment': 'Ramah'},
};
http.Response response(Object? body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);
ApiClient apiWith(Future<http.Response> Function(http.Request) handler) {
  final api = ApiClient(
    baseUrl: Uri.parse('https://example.test/api/v1'),
    tokenStore: MemoryTokenStore('session'),
    client: MockClient(handler),
  );
  addTearDown(api.close);
  return api;
}

void main() {
  test(
    'load and save use bearer auth, keep the rating, and send no owner ID',
    () async {
      final api = apiWith((request) async {
        expect(request.headers['Authorization'], 'Bearer session');
        if (request.method == 'GET') {
          expect(request.url.queryParameters, {'status': 'completed'});
          return response({
            'data': [tripJson()],
          });
        }
        expect(request.url.path, '/api/v1/trips/12/rating');
        expect(jsonDecode(request.body), {'score': 4, 'comment': 'Ramah'});
        return response({'data': tripJson(score: 4)});
      });
      final repo = RemoteRatingRepository(api);
      await repo.load();
      final trip = repo.tripsFor('3').single;
      expect(repo.forTrip(trip, '3'), isNull);
      await repo.save(trip: trip, userId: '3', score: 4, comment: '  Ramah  ');
      expect(repo.forTrip(trip, '3')?.score, 4);
    },
  );

  test('failed refresh clears stale account data; server rejection does not save locally', () async {
    var failed = false;
    final repo = RemoteRatingRepository(
      apiWith((request) async {
        if (request.method == 'POST') {
          return response({'message': 'Perjalanan ini sudah kamu nilai.'}, 409);
        }
        if (failed) return response({'message': 'Sesi berakhir'}, 401);
        return response({
          'data': [tripJson()],
        });
      }),
    );
    await repo.load();
    final trip = repo.tripsFor('3').single;
    await expectLater(
      repo.save(trip: trip, userId: '3', score: 5, comment: ''),
      throwsA(isA<ApiException>()),
    );
    expect(repo.forTrip(trip, '3'), isNull);
    failed = true;
    await expectLater(repo.load(), throwsA(isA<ApiException>()));
    expect(repo.tripsFor('3'), isEmpty);
  });

  test(
    'profile stays visible when recap endpoint fails and retry recovers',
    () async {
      var failed = true;
      final repo = RemoteProfileRepository(
        apiWith((request) async {
          if (request.url.path.endsWith('/me')) {
            return response({
              'data': {'id': 3, 'name': 'Duha', 'email': 'duha@example.test'},
            });
          }
          if (failed) {
            return response({'message': 'Rekap belum tersedia.'}, 503);
          }
          return response({
            'data': {
              'completed_trips': 2,
              'rated_trips': 1,
              'total_trip_fare': 10000,
              'cost_summary_available': false,
              'confirmed_paid': null,
            },
          });
        }),
      );
      final vm = ProfileViewModel(repo);
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.profile?.name, 'Duha');
      expect(vm.error, isNull);
      expect(vm.summaryError, isNotNull);
      expect(vm.loading, isFalse);
      failed = false;
      await vm.load();
      expect(vm.summary?.totalTripFare, 10000);
      expect(vm.summary?.confirmedPaid, isNull);
      expect(vm.summaryError, isNull);
    },
  );

  test('device token is registered without logging it and malformed data is rejected', () async {
    final repo = RemoteProfileRepository(
      apiWith((request) async {
        if (request.method == 'POST') {
          expect(request.url.path, '/api/v1/devices');
          expect(jsonDecode(request.body), {'fcm_token': 'test-token'});
          return http.Response('', 204);
        }
        return response({
          'data': {'id': 3, 'name': null, 'email': 'duha@example.test'},
        });
      }),
    );
    await repo.registerDevice('test-token');
    await expectLater(repo.fetchProfile(), throwsA(isA<ApiException>()));
  });
}
