import 'dart:math' as math;

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude)
    : assert(latitude >= -90 && latitude <= 90),
      assert(longitude >= -180 && longitude <= 180);
  final double latitude;
  final double longitude;

  factory GeoPoint.fromGeoJson(dynamic coordinate) {
    if (coordinate is! List ||
        coordinate.length < 2 ||
        coordinate[0] is! num ||
        coordinate[1] is! num) {
      throw const FormatException('Koordinat tidak valid');
    }
    final lon = (coordinate[0] as num).toDouble();
    final lat = (coordinate[1] as num).toDouble();
    if (!lat.isFinite || !lon.isFinite || lat.abs() > 90 || lon.abs() > 180) {
      throw const FormatException('Koordinat di luar batas');
    }
    return GeoPoint(lat, lon);
  }

  String get coordinateLabel =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

  double distanceTo(GeoPoint other) {
    const radians = math.pi / 180;
    final a =
        math.pow(math.sin((other.latitude - latitude) * radians / 2), 2) +
        math.cos(latitude * radians) *
            math.cos(other.latitude * radians) *
            math.pow(math.sin((other.longitude - longitude) * radians / 2), 2);
    return 6371000 * 2 * math.asin(math.sqrt(a.clamp(0, 1)));
  }
}

class MapLocation {
  const MapLocation({
    required this.label,
    required this.point,
    this.address = '',
    this.sourceId,
  });
  final String label;
  final String address;
  final GeoPoint point;
  final String? sourceId;

  factory MapLocation.pin(GeoPoint point, {String? label}) => MapLocation(
    label: label?.trim().isNotEmpty == true ? label!.trim() : 'Lokasi di peta',
    point: point,
  );

  /// Tempat yang sama dengan pin di [point].
  MapLocation at(GeoPoint point) => MapLocation(
    label: label,
    address: address,
    point: point,
    sourceId: sourceId,
  );
}

/// Jarak terjauh Dari/Ke dari jalur agar tebengannya muncul di pencarian.
/// Sejauh ini masih wajar ditempuh jalan kaki ke titik jemput.
const routeCorridorMeters = 500.0;

/// Sedekat ini dari garis jalur, sebuah tempat dianggap di tepi jalan yang
/// sama, jadi nama dan alamatnya tetap dipakai setelah pin ditempel ke jalur.
const roadsideMeters = 50.0;

class RoadRoute {
  RoadRoute({
    required Iterable<GeoPoint> points,
    required this.distanceMeters,
    required this.durationSeconds,
  }) : points = List.unmodifiable(points) {
    if (this.points.length < 2 ||
        !distanceMeters.isFinite ||
        distanceMeters <= 0 ||
        !durationSeconds.isFinite ||
        durationSeconds < 0) {
      throw const FormatException('Jalur jalan tidak valid');
    }
  }
  final List<GeoPoint> points;
  final double distanceMeters;
  final double durationSeconds;

  /// Panjang garis jalur (meter), dipakai menghitung posisi sepanjang jalur.
  late final double _length = [
    for (var i = 0; i < points.length - 1; i++)
      points[i].distanceTo(points[i + 1]),
  ].fold(0, (total, part) => total + part);

  /// Bagian jalur yang paling dekat dengan [target]: jaraknya (meter) dan
  /// letaknya di sepanjang jalur (0 = asal, 1 = tujuan).
  ({double meters, double fraction}) nearestTo(GeoPoint target) {
    const scale = 6371000 * math.pi / 180;
    final lonScale = scale * math.cos(target.latitude * math.pi / 180);
    var nearest = double.infinity;
    var along = 0.0;
    var nearestAlong = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final ax = (points[i].longitude - target.longitude) * lonScale;
      final ay = (points[i].latitude - target.latitude) * scale;
      final bx = (points[i + 1].longitude - target.longitude) * lonScale;
      final by = (points[i + 1].latitude - target.latitude) * scale;
      final dx = bx - ax;
      final dy = by - ay;
      final squared = dx * dx + dy * dy;
      final t = squared == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / squared).clamp(0.0, 1.0);
      final x = ax + t * dx;
      final y = ay + t * dy;
      final distance = math.sqrt(x * x + y * y);
      final length = points[i].distanceTo(points[i + 1]);
      if (distance < nearest) {
        nearest = distance;
        nearestAlong = along + t * length;
      }
      along += length;
    }
    // Bidang datar hanya teliti untuk jarak dekat; sejauh ini cukup ke titik
    // jalur terdekat di permukaan bumi.
    if (nearest > 50000) {
      nearest = points.map(target.distanceTo).reduce(math.min);
    }
    return (
      meters: nearest,
      fraction: _length == 0 ? 0 : (nearestAlong / _length).clamp(0.0, 1.0),
    );
  }

  double distanceTo(GeoPoint target) => nearestTo(target).meters;

  /// Titik di sepanjang jalur; 0 = asal, 1 = tujuan.
  GeoPoint pointAt(double fraction) {
    var remaining = fraction.clamp(0.0, 1.0) * _length;
    for (var i = 0; i < points.length - 1; i++) {
      final length = points[i].distanceTo(points[i + 1]);
      if (remaining <= length && length > 0) {
        final t = remaining / length;
        return GeoPoint(
          points[i].latitude +
              (points[i + 1].latitude - points[i].latitude) * t,
          points[i].longitude +
              (points[i + 1].longitude - points[i].longitude) * t,
        );
      }
      remaining -= length;
    }
    return points.last;
  }

  /// Titik di jalur yang paling dekat dari [target]; titik jemput selalu di sini
  /// supaya pengemudi tidak perlu keluar dari jalannya.
  GeoPoint closestPointTo(GeoPoint target) =>
      pointAt(nearestTo(target).fraction);
}

/// Lokasi dan geometry satu paket, supaya nama baru tidak memakai jalur lama.
class RideGeography {
  const RideGeography({
    required this.origin,
    required this.destination,
    required this.route,
  });
  final MapLocation origin;
  final MapLocation destination;
  final RoadRoute route;
}
