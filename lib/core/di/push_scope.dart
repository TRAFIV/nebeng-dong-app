import 'package:flutter/widgets.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/core/push/device_repository.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';

/// Menyediakan saluran notifikasi bila ada [PushClient] dan server REST.
///
/// Tanpa salah satunya (mode data latihan, tes, atau Firebase belum dipasang)
/// scope kosong dan aplikasi berjalan tanpa notifikasi.
class PushProvider extends StatefulWidget {
  const PushProvider({
    super.key,
    this.client,
    this.devices,
    required this.child,
  });

  final PushClient? client;

  /// Repository suntikan untuk tes; tanpa ini dibuat dari [ApiClientScope].
  final DeviceRepository? devices;
  final Widget child;

  @override
  State<PushProvider> createState() => _PushProviderState();
}

class _PushProviderState extends State<PushProvider> {
  DeviceRepository? _owned;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.devices == null && _owned == null) {
      final api = ApiClientScope.maybeOf(context);
      if (api != null) _owned = RemoteDeviceRepository(api);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = widget.client;
    final devices = widget.devices ?? _owned;
    return PushScope(
      client: client != null && devices != null ? client : null,
      devices: client != null ? devices : null,
      child: widget.child,
    );
  }
}

class PushScope extends InheritedWidget {
  const PushScope({
    super.key,
    required this.client,
    required this.devices,
    required super.child,
  });

  final PushClient? client;
  final DeviceRepository? devices;

  static PushScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PushScope>();

  @override
  bool updateShouldNotify(PushScope oldWidget) =>
      !identical(client, oldWidget.client) ||
      !identical(devices, oldWidget.devices);
}
