import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';

abstract class CostRepository extends ChangeNotifier {
  bool get isSimulation;

  List<CostShare> get costShares;

  Future<List<CostShare>> fetchCostShares({bool simulateError = false});

  Future<CostShare> declarePayment(String costShareId);

  void clear() {}
}

class CostRepositoryException implements Exception {
  const CostRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}
