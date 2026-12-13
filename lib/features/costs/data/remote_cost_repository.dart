import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/cost_share_json.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';

class RemoteCostRepository extends CostRepository {
  RemoteCostRepository(this._api);

  final ApiClient _api;
  List<CostShare> _costShares = const [];

  @override
  bool get isSimulation => false;

  @override
  List<CostShare> get costShares => _costShares;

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
