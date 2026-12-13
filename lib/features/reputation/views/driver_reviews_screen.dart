import 'package:flutter/material.dart';
import 'package:praktikum_mobile/core/di/api_client_scope.dart';
import 'package:praktikum_mobile/features/reputation/data/driver_rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/models/driver_review.dart';
import 'package:praktikum_mobile/features/reputation/viewmodels/driver_reviews_view_model.dart';
import 'package:praktikum_mobile/shared/utils/trip_date_format.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

class DriverReviewsScreen extends StatefulWidget {
  const DriverReviewsScreen({
    super.key,
    required this.driverId,
    required this.driverName,
  });

  final String? driverId;
  final String driverName;

  @override
  State<DriverReviewsScreen> createState() => _DriverReviewsScreenState();
}

class _DriverReviewsScreenState extends State<DriverReviewsScreen> {
  DriverReviewsViewModel? _model;
  ApiClientScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.dependOnInheritedWidgetOfExactType<ApiClientScope>();
    if (_model != null && identical(scope, _scope)) return;
    _scope = scope;
    final api = scope?.client;
    _model?.dispose();
    _model = DriverReviewsViewModel(
      api == null
          ? LocalDriverRatingRepository(widget.driverId)
          : RemoteDriverRatingRepository(api, widget.driverId),
    )..loadNext();
  }

  @override
  void dispose() {
    _model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model!;
    return Scaffold(
      appBar: AppBar(title: const Text('Ulasan Pengemudi')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: model,
          builder: (context, _) {
            if (model.count == 0) {
              if (model.loading) return const LoadingView();
              if (model.error != null) {
                return ErrorView(
                  message: model.error!,
                  onRetry: model.loadNext,
                );
              }
              return const EmptyView(message: 'Belum ada ulasan');
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: 1 + model.count + (model.hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.ms),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _Summary(
                    name: widget.driverName,
                    summary: model.summary!,
                    local: _scope?.client == null,
                  );
                }
                if (index <= model.count) {
                  return _ReviewCard(model.reviewAt(index - 1));
                }
                if (model.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  children: [
                    if (model.error != null)
                      Text(model.error!, style: AppTextStyles.bodyMedium),
                    OutlinedButton(
                      onPressed: model.loadNext,
                      child: Text(
                        model.error == null ? 'Muat lebih banyak' : 'Coba Lagi',
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.name,
    required this.summary,
    required this.local,
  });
  final String name;
  final ReviewSummary summary;
  final bool local;

  @override
  Widget build(BuildContext context) {
    final average =
        summary.average?.toStringAsFixed(1).replaceAll('.', ',') ?? '–';
    return Container(
      decoration: AppDecorations.card,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: name, size: 44),
              const SizedBox(width: AppSpacing.ms),
              Expanded(child: Text(name, style: AppTextStyles.title)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$average / 5',
                style: AppTextStyles.headingLarge.copyWith(
                  color: AppColors.brandStrong,
                ),
              ),
              Text(
                '${summary.total} penilaian',
                style: AppTextStyles.labelLarge,
              ),
            ],
          ),
          Text(
            local ? 'Data latihan' : 'Rata-rata dari ulasan penumpang',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.ms),
          for (var i = 5; i >= 1; i--)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Text('$i', style: AppTextStyles.labelLarge),
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: AppColors.brand,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: summary.total == 0
                          ? 0
                          : summary.distribution[i]! / summary.total,
                      color: AppColors.brand,
                      backgroundColor: AppColors.brandSubtle,
                      minHeight: 8,
                      borderRadius: AppRadius.pill,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.ms),
                  Text(
                    '${summary.distribution[i]}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);
  final DriverReview review;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppDecorations.card,
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.ms,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(review.name, style: AppTextStyles.labelLarge),
            Text(formatTripDate(review.date), style: AppTextStyles.caption),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          container: true,
          label: '${review.score} dari 5 bintang',
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= review.score
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: AppColors.brand,
                ),
            ],
          ),
        ),
        if (review.comment?.isNotEmpty == true) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(review.comment!, style: AppTextStyles.bodyMedium),
        ],
      ],
    ),
  );
}
