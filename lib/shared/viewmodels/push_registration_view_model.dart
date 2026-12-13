import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/push/device_repository.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';
import 'package:praktikum_mobile/core/view_model.dart';

class PushRegistrationViewModel extends ViewModel {
  PushRegistrationViewModel({
    required this.client,
    required this.devices,
    this.onReceived,
  });

  final PushClient client;
  final DeviceRepository devices;

  final VoidCallback? onReceived;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _started = false;
  String? _token;
  PushMessage? _pendingMessage;
  String? _error;

  String? get registeredToken => _token;

  String? get error => _error;

  PushMessage? get pendingMessage => _pendingMessage;

  PushMessage? takePendingMessage() {
    final message = _pendingMessage;
    _pendingMessage = null;
    return message;
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _subscriptions
      ..add(client.opened.listen(_open))
      ..add(client.received.listen((_) => onReceived?.call()))
      ..add(client.tokenRefreshes.listen(_register));

    final launch = await client.takeLaunchMessage();
    if (launch != null) _open(launch);

    try {
      final token = await client.enable();
      if (token != null) await _register(token);
    } on Object catch (error) {
      _fail('Izin/token notifikasi gagal: $error');
    }
  }

  Future<void> _register(String token) async {
    if (isDisposed) return;
    try {
      await devices.register(token);
      _token = token;
      _error = null;
      publish();
    } on Object catch (error) {
      _fail('Token notifikasi gagal dikirim: $error');
    }
  }

  Future<void> stop() async {
    _cancelSubscriptions();
    final token = _token;
    _token = null;
    _started = false;
    if (token != null) {
      try {
        await devices.unregister(token);
      } on Object catch (error) {
        _fail('Token notifikasi gagal dilepas: $error');
      }
    }
    try {
      await client.disable();
    } on Object catch (error) {
      _fail('Token notifikasi gagal dihapus: $error');
    }
  }

  void _open(PushMessage message) {
    _pendingMessage = message;
    publish();
  }

  void _fail(String message) {
    _error = message;
    debugPrint(message);
    publish();
  }

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}
