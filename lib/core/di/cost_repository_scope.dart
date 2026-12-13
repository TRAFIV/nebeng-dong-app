import 'package:flutter/material.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/remote_cost_repository.dart';

/// Satu repository ongkos per sesi aplikasi, supaya deklarasi "Sudah bayar"
/// terlihat sama di Riwayat dan Rincian.
///
/// Owns only repositories created here; injected instances belong to callers.
/// Tanpa repository suntikan: pakai server bila [ApiClientScope] berisi klien
/// (`API_BASE_URL` diisi), selain itu data latihan lokal.
class CostRepositoryProvider extends StatefulWidget {
  const CostRepositoryProvider({
    super.key,
    this.repository,
    required this.child,
  });
  final CostRepository? repository;
  final Widget child;
  @override
  State<CostRepositoryProvider> createState() => _CostRepositoryProviderState();
}

class _CostRepositoryProviderState extends State<CostRepositoryProvider> {
  CostRepository? _owned;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.repository == null) _owned ??= _createDefault();
  }

  CostRepository _createDefault() {
    final api = ApiClientScope.maybeOf(context);
    return api == null ? LocalCostRepository() : RemoteCostRepository(api);
  }

  @override
  void didUpdateWidget(CostRepositoryProvider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      if (widget.repository != null) {
        _owned?.dispose();
        _owned = null;
      } else {
        _owned ??= _createDefault();
      }
    }
  }

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CostRepositoryScope(
    repository: widget.repository ?? _owned!,
    child: widget.child,
  );
}

class CostRepositoryScope extends InheritedWidget {
  const CostRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });
  final CostRepository repository;
  static CostRepository? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<CostRepositoryScope>()
      ?.repository;
  @override
  bool updateShouldNotify(CostRepositoryScope oldWidget) =>
      !identical(repository, oldWidget.repository);
}
