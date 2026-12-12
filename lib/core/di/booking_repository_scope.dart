import 'package:flutter/material.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/remote_booking_repository.dart';

/// Provider siklus hidup BookingRepository di level root aplikasi.
///
/// Tanpa repository suntikan: memakai [RemoteBookingRepository] bila
/// [ApiClientScope] berisi klien (`API_BASE_URL` diisi), selain itu memakai
/// [LocalBookingRepository] (data latihan).
class BookingRepositoryProvider extends StatefulWidget {
  const BookingRepositoryProvider({
    super.key,
    this.repository,
    required this.child,
  });

  final BookingRepository? repository;
  final Widget child;

  @override
  State<BookingRepositoryProvider> createState() =>
      _BookingRepositoryProviderState();
}

class _BookingRepositoryProviderState extends State<BookingRepositoryProvider> {
  BookingRepository? _owned;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.repository == null) _owned ??= _createDefault();
  }

  BookingRepository _createDefault() {
    final api = ApiClientScope.maybeOf(context);
    return api == null
        ? LocalBookingRepository()
        : RemoteBookingRepository(api);
  }

  @override
  void didUpdateWidget(BookingRepositoryProvider oldWidget) {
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
  Widget build(BuildContext context) => BookingRepositoryScope(
    repository: widget.repository ?? _owned!,
    child: widget.child,
  );
}

class BookingRepositoryScope extends InheritedWidget {
  const BookingRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });

  final BookingRepository repository;

  static BookingRepository? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<BookingRepositoryScope>()
      ?.repository;

  static BookingRepository of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'BookingRepositoryScope tidak ditemukan di konteks');
    return scope!;
  }

  @override
  bool updateShouldNotify(BookingRepositoryScope oldWidget) =>
      !identical(repository, oldWidget.repository);
}
