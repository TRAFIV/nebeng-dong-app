import 'dart:async';

import 'package:praktikum_mobile/core/push/device_repository.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';

class FakePushClient implements PushClient {
  FakePushClient({this.token = 'token-hp-1', this.launchMessage});

  /// `null` = penumpang menolak izin notifikasi.
  String? token;
  PushMessage? launchMessage;
  int enableCalls = 0;
  bool disabled = false;
  final _opened = StreamController<PushMessage>.broadcast();
  final _received = StreamController<PushMessage>.broadcast();
  final _refreshes = StreamController<String>.broadcast();

  void tap(PushMessage message) => _opened.add(message);
  void receive(PushMessage message) => _received.add(message);
  void refreshToken(String value) => _refreshes.add(value);

  @override
  Future<String?> enable() async {
    enableCalls++;
    return token;
  }

  @override
  Stream<String> get tokenRefreshes => _refreshes.stream;

  @override
  Stream<PushMessage> get opened => _opened.stream;

  @override
  Stream<PushMessage> get received => _received.stream;

  @override
  Future<PushMessage?> takeLaunchMessage() async {
    final message = launchMessage;
    launchMessage = null;
    return message;
  }

  @override
  Future<void> disable() async => disabled = true;
}

class FakeDeviceRepository implements DeviceRepository {
  final List<String> registered = [];
  final List<String> unregistered = [];
  Object? registerError;

  @override
  Future<void> register(String fcmToken) async {
    if (registerError != null) throw registerError!;
    registered.add(fcmToken);
  }

  @override
  Future<void> unregister(String fcmToken) async => unregistered.add(fcmToken);
}
