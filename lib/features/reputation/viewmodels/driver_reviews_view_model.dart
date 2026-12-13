import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/reputation/data/driver_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/models/driver_review.dart';

class DriverReviewsViewModel extends ViewModel {
  DriverReviewsViewModel(this._repository);
  final DriverRatingRepository _repository;
  final _reviews = <DriverReview>[];
  int _nextPage = 1;
  ReviewSummary? _summary;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  int get count => _reviews.length;
  DriverReview reviewAt(int index) => _reviews[index];
  ReviewSummary? get summary => _summary;
  bool get loading => _loading;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadNext() async {
    if (_loading || !_hasMore || isDisposed) return;
    _loading = true;
    _error = null;
    publish();
    try {
      final result = await _repository.fetch(_nextPage);
      if (isDisposed) return;
      _summary = result.summary;
      _reviews.addAll(result.reviews);
      _hasMore = result.hasMore;
      _nextPage++;
    } on ApiException catch (error) {
      _error = error.message;
    } finally {
      _loading = false;
      publish();
    }
  }
}
