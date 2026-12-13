import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/cost_share_json.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';

/// Ongkos dari REST API kelompok (`GET /cost-shares`,
/// `POST /cost-shares/{id}/declare-payment`).
///
/// Mengikuti contoh `RemoteRideRepository`: repository cukup memanggil
/// [ApiClient] dan membaca JSON; header, token, batas waktu dan pesan error
/// sudah diurus ApiClient. Kegagalan dilempar sebagai `ApiException` dan
/// ditampilkan ViewModel apa adanya — menggantikan `CostRepositoryException`
/// lokal (lihat `docs/architecture/panduan-backend-flutter.md` bagian 4).
class RemoteCostRepository extends CostRepository {
  RemoteCostRepository(this._api);

  final ApiClient _api;
  List<CostShare> _costShares = const [];

  @override
  bool get isSimulation => false;

  @override
  List<CostShare> get costShares => _costShares;

  /// [simulateError] hanya untuk latihan dengan data lokal dan diabaikan di sini.
  @override
  Future<List<CostShare>> fetchCostShares({bool simulateError = false}) async {
    final json = await _api.get('cost-shares');
    _costShares = List.unmodifiable(parseResponse(json, costSharesFromJson));
    notifyListeners();
    return _costShares;
  }

  @override
  void clear() {
    _costShares = const [];
    notifyListeners();
  }

  @override
  Future<CostShare> declarePayment(String costShareId) async {
    final json = await _api.post('cost-shares/$costShareId/declare-payment');
    final updated = parseResponse(json, costShareFromJson);
    _costShares = List.unmodifiable([
      for (final share in _costShares)
        if (share.id == updated.id) updated else share,
    ]);
    notifyListeners();
    return updated;
  }
}
