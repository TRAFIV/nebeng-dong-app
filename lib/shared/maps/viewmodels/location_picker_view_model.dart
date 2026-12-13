import 'dart:async';

import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/shared/maps/services/open_map_service.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/utils/distance_format.dart';

class LocationPickerViewModel extends ViewModel {
  LocationPickerViewModel({
    required this.service,
    MapLocation? initialLocation,
    this.route,
    this.walkFrom,
  }) : _selected = initialLocation == null || route == null
           ? initialLocation
           : initialLocation.at(route.closestPointTo(initialLocation.point)),
       _address = initialLocation?.address ?? '',
       _label = initialLocation?.label ?? '';

  final MapService service;

  /// Jalur tebengan; bila ada, pin selalu ditempel ke jalur ini.
  final RoadRoute? route;

  /// Tempat penumpang ("Dari" saat mencari), untuk menghitung jalan kakinya.
  final GeoPoint? walkFrom;
  Timer? _reverseDebounce;
  int _generation = 0;
  bool _resolving = false;
  String? _addressError;
  MapLocation? _selected;
  String _address;
  String _label;
  bool _labelEdited = false;
  MapLocation? get selected => _selected;
  String get address => _address;
  String get label => _label;
  bool get resolving => _resolving;
  String? get addressError => _addressError;

  /// Jarak (meter) dari titik yang dipilih ke pin yang ditempel di jalur.
  double _snapMeters = 0;

  /// Penjelasan bila pin dipindahkan ke jalur, bukan di titik yang dipilih.
  String? get snapNote => _snapMeters < _noticeableMeters
      ? null
      : 'Pin dipindah ke jalur tebengan, ± ${formatDistance(_snapMeters)} '
            'dari titik pilihanmu.';
  static const _noticeableMeters = 20.0;

  /// Jauhnya pin dari tempat penumpang; `null` bila tempatnya tidak diketahui.
  String? get walkNote {
    final from = walkFrom;
    final pin = _selected?.point;
    if (from == null || pin == null) return null;
    final meters = from.distanceTo(pin);
    return meters < _noticeableMeters
        ? 'Titik jemput persis di dekat tempatmu.'
        : 'Titik jemput ± ${formatDistance(meters)} dari tempatmu (garis lurus).';
  }

  /// Dengan [route], pin hanya bisa berada di jalan yang dilewati tebengan.
  GeoPoint _snap(GeoPoint point) {
    final snapped = route?.closestPointTo(point) ?? point;
    _snapMeters = point.distanceTo(snapped);
    return snapped;
  }

  bool get canConfirm =>
      _selected != null && !_resolving && _address.trim().isNotEmpty;

  void _invalidate() {
    _reverseDebounce?.cancel();
    _generation++;
  }

  void placePin(GeoPoint target) {
    if (isDisposed) return;
    _invalidate();
    final point = _snap(target);
    final generation = _generation;
    _selected = MapLocation.pin(point);
    if (!_labelEdited) _label = '';
    _address = '';
    _resolving = true;
    _addressError = null;
    publish();
    _reverseDebounce = Timer(
      const Duration(milliseconds: 650),
      () => _resolveAddress(point, generation),
    );
  }

  Future<void> _resolveAddress(GeoPoint point, int generation) async {
    try {
      final place = await service.reverseGeocode(point);
      if (isDisposed || generation != _generation) return;
      _resolving = false;
      if (place == null || place.address.trim().isEmpty) {
        _addressError =
            'Alamat belum ditemukan. Geser pin atau isi alamatnya sendiri.';
      } else {
        _selected = MapLocation(
          label: place.label,
          address: place.address,
          point: point,
          sourceId: place.sourceId,
        );
        _address = place.address;
        if (!_labelEdited) _label = place.label;
      }
    } catch (error) {
      if (isDisposed || generation != _generation) return;
      _resolving = false;
      _addressError = error is MapServiceException
          ? error.message
          : 'Alamat gagal dimuat. Isi alamat atau coba lagi.';
    }
    publish();
  }

  void selectPlace(MapLocation place) {
    // Alamat tempat yang agak jauh bukan alamat titik jemputnya, jadi alamat
    // pinnya dicari sendiri.
    if (route != null && route!.distanceTo(place.point) > roadsideMeters) {
      _labelEdited = false;
      return placePin(place.point);
    }
    _invalidate();
    _selected = place.at(_snap(place.point));
    _label = place.label;
    _labelEdited = false;
    _address = place.address;
    _addressError = null;
    _resolving = false;
    publish();
  }

  void setAddress(String value) {
    _invalidate();
    _address = value;
    _resolving = false;
    _addressError = null;
    publish();
  }

  void setLabel(String value) {
    _labelEdited = true;
    _label = value;
    publish();
  }

  void retry() {
    if (_selected != null) placePin(_selected!.point);
  }

  MapLocation? confirm() {
    if (isDisposed || !canConfirm) return null;
    return MapLocation(
      label: _label.trim().isEmpty ? _address.trim() : _label.trim(),
      address: _address.trim(),
      point: _selected!.point,
      sourceId: _selected!.sourceId,
    );
  }

  @override
  void dispose() {
    _invalidate();
    super.dispose();
  }
}
