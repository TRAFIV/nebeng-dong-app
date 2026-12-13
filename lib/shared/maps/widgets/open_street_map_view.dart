import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:praktikum_mobile/shared/maps/services/open_map_service.dart';
import 'package:praktikum_mobile/shared/maps/widgets/osm_tile_provider.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/utils/distance_format.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';
import 'package:praktikum_mobile/core/di/map_service_scope.dart';

LatLng mapLatLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

/// Penanda tambahan di peta, mis. titik jemput atau perkiraan kendaraan.
class MapMarker {
  const MapMarker({
    required this.point,
    required this.label,
    required this.icon,
    required this.color,
  });
  final GeoPoint point;
  final String label;
  final IconData icon;
  final Color color;
}

class OpenStreetMapView extends StatefulWidget {
  const OpenStreetMapView({
    super.key,
    this.controller,
    this.center = MapConfig.padangCenter,
    this.selected,
    this.geography,
    this.onTap,
    this.markers = const [],
    this.walkFrom,
    this.interactive = true,
    this.fitRoute = true,
  });
  final MapController? controller;
  final GeoPoint center;
  final GeoPoint? selected;
  final RideGeography? geography;
  final ValueChanged<GeoPoint>? onTap;

  final List<MapMarker> markers;

  /// Tempat penumpang; ditandai dan dihubungkan garis putus-putus berjarak ke
  /// [selected], supaya terlihat harus jalan ke mana.
  final GeoPoint? walkFrom;

  /// Lebih jauh dari ini, peta tetap dekat di pin supaya jalannya terbaca.
  static const _maxWalkFit = 2000.0;

  /// Garis jalan kaki; `null` bila penumpang sudah di titik jemputnya.
  (GeoPoint, GeoPoint)? get _walk {
    final from = walkFrom;
    final to = selected;
    if (from == null || to == null || from.distanceTo(to) < 20) return null;
    return (from, to);
  }

  /// False bila peta ada di halaman yang digulir, agar gulirannya tidak macet.
  final bool interactive;

  /// True: seluruh jalur terlihat. False: dekat di sekitar [center].
  final bool fitRoute;
  @override
  State<OpenStreetMapView> createState() => _OpenStreetMapViewState();
}

class _OpenStreetMapViewState extends State<OpenStreetMapView> {
  bool _tileError = false;
  bool _errorScheduled = false;
  int _retry = 0;
  void _failed() {
    if (_tileError || _errorScheduled) return;
    _errorScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _tileError = true;
        _errorScheduled = false;
      });
    });
  }

  Future<void> _link(String url) async {
    bool opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (opened || !mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tautan peta'),
        content: SelectableText(url),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  /// Sumber peta dan jalur wajib disebut (lisensi ODbL); rinciannya dibuka
  /// dari tulisan kecil di pojok peta agar tidak memakan layar.
  void _showCredits(RideGeography? geography) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('© OpenStreetMap contributors'),
            subtitle: const Text('Data peta'),
            onTap: () => _link('https://www.openstreetmap.org/copyright'),
          ),
          if (geography != null)
            ListTile(
              title: const Text('OSRM / FOSSGIS'),
              subtitle: const Text('Perhitungan jalur'),
              onTap: () => _link('https://routing.openstreetmap.de/about.html'),
            ),
          ListTile(
            title: const Text('Perbaiki peta'),
            subtitle: const Text('Laporkan jalan atau tempat yang salah'),
            onTap: () => _link('https://www.openstreetmap.org/fixthemap'),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final geography = widget.geography;
    final walk = widget._walk;
    final enableTiles = MapServiceScope.maybeOf(context)?.enableTiles ?? true;
    Marker marker(GeoPoint point, String label, Color color) => Marker(
      point: mapLatLng(point),
      width: 48,
      height: 48,
      alignment: Alignment.topCenter,
      child: Semantics(
        label: label,
        child: Tooltip(
          message: label,
          child: Icon(Icons.location_on, size: 48, color: color),
        ),
      ),
    );
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: widget.controller,
                  options: MapOptions(
                    initialCenter: mapLatLng(widget.center),
                    initialZoom: geography != null && !widget.fitRoute
                        ? 16
                        : 13,
                    minZoom: 3,
                    interactionOptions: InteractionOptions(
                      flags: widget.interactive
                          ? InteractiveFlag.all
                          : InteractiveFlag.none,
                    ),
                    maxZoom: 19,
                    initialCameraFit: geography == null || !widget.fitRoute
                        ? walk == null ||
                                  walk.$1.distanceTo(walk.$2) >
                                      OpenStreetMapView._maxWalkFit
                              ? null
                              : CameraFit.coordinates(
                                  coordinates: [
                                    mapLatLng(walk.$1),
                                    mapLatLng(walk.$2),
                                  ],
                                  // Jarak dekat diperbesar supaya pin tidak
                                  // menutupi tempat penumpang.
                                  maxZoom: 18,
                                  padding: const EdgeInsets.all(
                                    AppSizes.touchTarget,
                                  ),
                                )
                        : CameraFit.bounds(
                            bounds: LatLngBounds.fromPoints(
                              geography.route.points.map(mapLatLng).toList(),
                            ),
                            padding: const EdgeInsets.all(AppSpacing.lg),
                          ),
                    onTap: widget.onTap == null
                        ? null
                        : (_, point) => widget.onTap!(
                            GeoPoint(point.latitude, point.longitude),
                          ),
                  ),
                  children: [
                    if (enableTiles)
                      _OsmTiles(key: ValueKey(_retry), onError: _failed),
                    if (geography != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: geography.route.points
                                .map(mapLatLng)
                                .toList(),
                            color: AppColors.brand,
                            strokeWidth: 5,
                          ),
                        ],
                      ),
                    if (walk != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: [mapLatLng(walk.$1), mapLatLng(walk.$2)],
                            color: AppColors.textPrimary,
                            strokeWidth: 3,
                            pattern: StrokePattern.dashed(
                              segments: const [10, 7],
                            ),
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (widget.walkFrom case final from?)
                          Marker(
                            point: mapLatLng(from),
                            width: 28,
                            height: 28,
                            child: Semantics(
                              container: true,
                              label: 'Tempatmu',
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.textPrimary,
                                  shape: BoxShape.circle,
                                  border: Border.fromBorderSide(
                                    BorderSide(
                                      color: AppColors.surface,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  Icons.person_rounded,
                                  size: 16,
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                          ),
                        if (widget.walkFrom case final from?)
                          _sideLabel(from, 'Tempatmu'),
                        if (walk != null)
                          _sideLabel(
                            GeoPoint(
                              (walk.$1.latitude + walk.$2.latitude) / 2,
                              (walk.$1.longitude + walk.$2.longitude) / 2,
                            ),
                            '± ${formatDistance(walk.$1.distanceTo(walk.$2))}',
                          ),
                        if (geography != null) ...[
                          marker(
                            geography.origin.point,
                            'Asal: ${geography.origin.label}',
                            AppColors.brand,
                          ),
                          marker(
                            geography.destination.point,
                            'Tujuan: ${geography.destination.label}',
                            AppColors.accent,
                          ),
                        ],
                        for (final item in widget.markers)
                          Marker(
                            point: mapLatLng(item.point),
                            width: 36,
                            height: 36,
                            child: Semantics(
                              label: item.label,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: item.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.surface,
                                    width: 3,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.cardShadow,
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 18,
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                          ),
                        if (widget.selected != null)
                          marker(
                            widget.selected!,
                            'Pin pilihan',
                            AppColors.brandStrong,
                          ),
                      ],
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: _MapCredit(onTap: () => _showCredits(geography)),
                ),
                if (_tileError)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Material(
                      color: AppColors.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Peta gagal dimuat. Periksa internet.',
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() {
                                _tileError = false;
                                _retry++;
                              }),
                              child: const Text('Ulangi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Tulisan kecil di kanan sebuah titik, supaya tidak tertutup pin.
Marker _sideLabel(GeoPoint point, String text) => Marker(
  point: mapLatLng(point),
  width: 120,
  height: 28,
  alignment: Alignment.centerRight,
  child: ExcludeSemantics(
    // Isinya juga tertulis di bawah peta atau dibacakan penandanya.
    child: IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(left: 20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.pill,
              border: Border.fromBorderSide(
                BorderSide(color: AppColors.textPrimary),
              ),
            ),
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// Tulisan "© OpenStreetMap" di pojok peta; area sentuhnya tetap 48.
class _MapCredit extends StatelessWidget {
  const _MapCredit({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '© OpenStreetMap, sumber peta',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.touchTarget,
          minHeight: AppSizes.touchTarget,
        ),
        child: Align(
          alignment: Alignment.bottomRight,
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: AppColors.surface.withValues(alpha: 0.85),
            child: Text(
              '© OpenStreetMap',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Keep one HTTP/cache provider per tile layer, including when a pin moves.
/// TileLayer disposes the provider; a retry creates a fresh layer/provider.
class _OsmTiles extends StatefulWidget {
  const _OsmTiles({super.key, required this.onError});
  final VoidCallback onError;

  @override
  State<_OsmTiles> createState() => _OsmTilesState();
}

class _OsmTilesState extends State<_OsmTiles> {
  late final _provider = createOsmTileProvider();

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: MapConfig.tileUrl,
    userAgentPackageName: 'com.example.praktikum_mobile',
    tileProvider: _provider,
    errorTileCallback: (_, _, _) => widget.onError(),
  );
}
