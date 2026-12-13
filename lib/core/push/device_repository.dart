import 'package:praktikum_mobile/core/network/api_client.dart';

abstract interface class DeviceRepository {
  Future<void> register(String fcmToken);
  Future<void> unregister(String fcmToken);
}

class RemoteDeviceRepository implements DeviceRepository {
  const RemoteDeviceRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> register(String fcmToken) => _api.post(
    'devices',
    body: {'fcm_token': fcmToken, 'platform': 'android'},
  );

  @override
  Future<void> unregister(String fcmToken) =>
      _api.delete('devices', body: {'fcm_token': fcmToken});
}
