import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/features/reputation/models/driver_review.dart';

abstract interface class DriverRatingRepository {
  Future<DriverReviewPage> fetch(int page);
}

class RemoteDriverRatingRepository implements DriverRatingRepository {
  RemoteDriverRatingRepository(this.api, this.driverId);
  final ApiClient api;
  final String? driverId;

  @override
  Future<DriverReviewPage> fetch(int page) async {
    final id = int.tryParse(driverId ?? '');
    if (id == null || id < 1) {
      throw const ApiException(
        ApiErrorKind.invalidResponse,
        'Data pengemudi belum lengkap. Muat ulang daftar tebengan.',
      );
    }
    final raw = await api.get('drivers/$id/ratings', query: {'page': '$page'});
    return parseResponse(raw, (value) {
      final data = asJsonMap(value);
      final summary = data.readMap('summary');
      final counts = summary.readMap('distribution');
      final meta = data.readMap('meta');
      return (
        summary: (
          average: summary.readOrNull<num>('average')?.toDouble(),
          total: summary.read<int>('total'),
          distribution: {
            for (var i = 1; i <= 5; i++) i: counts.read<int>('$i'),
          },
        ),
        reviews: [
          for (final entry in data.readMapList('reviews'))
            (
              name: entry.read<String>('reviewer_name'),
              score: entry.read<int>('score'),
              comment: entry.readOrNull<String>('comment')?.trim(),
              date: DateTime.parse(entry.read<String>('created_at')),
            ),
        ],
        hasMore: meta.read<int>('current_page') < meta.read<int>('last_page'),
      );
    });
  }
}

class LocalDriverRatingRepository implements DriverRatingRepository {
  LocalDriverRatingRepository(this.driverId);
  final String? driverId;

  @override
  Future<DriverReviewPage> fetch(int page) async {
    final reviews = <DriverReview>[
      if (driverId == 'taris') ...[
        (
          name: 'Siti R.',
          score: 5,
          comment: 'Tepat waktu dan ramah.',
          date: DateTime(2026, 12, 7),
        ),
        (name: 'A***', score: 4, comment: null, date: DateTime(2026, 12, 5)),
      ],
    ];
    return (
      summary: (
        average: reviews.isEmpty
            ? null
            : reviews.fold<int>(0, (sum, r) => sum + r.score) / reviews.length,
        total: reviews.length,
        distribution: {
          for (var i = 1; i <= 5; i++)
            i: reviews.where((r) => r.score == i).length,
        },
      ),
      reviews: reviews,
      hasMore: false,
    );
  }
}
