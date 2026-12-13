import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';

import '../models/passenger_profile.dart';
import 'profile_repository.dart';
import 'reputation_json.dart';

class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository(this._api);
  final ApiClient _api;
  @override
  bool get isSimulation => false;
  @override
  Future<PassengerProfile> fetchProfile() async =>
      parseResponse(await _api.get('me'), profileFromJson);
  @override
  Future<PassengerSummary> fetchSummary() async =>
      parseResponse(await _api.get('me/summary'), summaryFromJson);
}
