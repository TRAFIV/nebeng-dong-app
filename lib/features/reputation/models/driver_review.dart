typedef DriverReview = ({
  String name,
  int score,
  String? comment,
  DateTime date,
});

typedef ReviewSummary = ({
  double? average,
  int total,
  Map<int, int> distribution,
});

typedef DriverReviewPage = ({
  ReviewSummary summary,
  List<DriverReview> reviews,
  bool hasMore,
});
