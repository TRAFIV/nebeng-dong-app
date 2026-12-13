import '../widgets/profile_masthead.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

import '../models/trip_rating.dart';
import 'rating_screen.dart';

import '../widgets/expense_chart.dart';

import 'package:praktikum_mobile/core/di/profile_repository_scope.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';

import '../data/profile_repository.dart';
import '../data/rating_repository.dart';
import '../viewmodels/profile_view_model.dart';
import 'rating_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.ratingRepository,
    required this.onLogout,
    this.repository,
    this.onRatingsChanged,
  });
  final RatingRepository ratingRepository;
  final Future<void> Function() onLogout;
  final ProfileRepository? repository;

  /// Dipanggil setelah penumpang menilai, agar modul lain memuat ulang.
  final VoidCallback? onRatingsChanged;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ProfileViewModel? _vm;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind();
  }

  void _bind() {
    final repository =
        widget.repository ??
        ProfileRepositoryScope.maybeOf(context) ??
        const LocalProfileRepository();
    if (_vm?.repository == repository &&
        _vm?.ratingRepository == widget.ratingRepository) {
      return;
    }
    _vm?.dispose();
    _vm = ProfileViewModel(
      repository,
      ratingRepository: widget.ratingRepository,
    )..load();
  }

  @override
  void dispose() {
    _vm?.dispose();
    super.dispose();
  }

  Future<void> _ratings() async {
    final vm = _vm!;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RatingHistoryScreen(
          repository: widget.ratingRepository,
          userId: vm.profile!.id,
        ),
      ),
    );
    if (!mounted) return;
    widget.onRatingsChanged?.call();
    if (vm == _vm) await vm.load();
  }

  Future<void> _rate(RatingTrip trip) async {
    final vm = _vm!;
    final userId = vm.profile!.id;
    final result = await Navigator.of(context).push<TripRating>(
      MaterialPageRoute(
        builder: (_) => RatingScreen(
          trip: trip,
          userId: userId,
          repository: widget.ratingRepository,
        ),
      ),
    );
    if (!mounted || vm != _vm || result == null) return;
    widget.onRatingsChanged?.call();
    await vm.load(justRated: trip.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Penilaian ${result.score}/5 tersimpan. Makasih!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _vm!,
    builder: (context, _) {
      final vm = _vm!;
      final profile = vm.profile;

      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const ProfileMasthead(),
              Stack(
                children: [
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 32,
                    child: DecoratedBox(decoration: ProfileMasthead.background),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: AppDecorations.floating,
                      padding: const EdgeInsets.all(20),
                      child: vm.loading
                          ? const LoadingView(message: 'Memuat profil kamu...')
                          : vm.error != null
                          ? ErrorView(message: vm.error!, onRetry: vm.load)
                          : profile == null
                          ? const SizedBox.shrink()
                          : Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.brandSubtle,
                                      width: 2,
                                    ),
                                  ),
                                  child: UserAvatar(
                                    name: profile.name,
                                    size: 60,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name,
                                        style: AppTextStyles.headingLarge,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        profile.email,
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!vm.loading && profile != null) ...[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          const Text('Statistik', style: AppTextStyles.title),
                          if (vm.repository.isSimulation)
                            const StatusBadge(
                              label: 'Data latihan',
                              tone: StatusTone.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _Stat(
                              value: vm.completedTrips?.toString() ?? '—',
                              label: 'Perjalanan selesai',
                              icon: Icons.route_rounded,
                              highlighted: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _Stat(
                              value: vm.ratedTrips?.toString() ?? '—',
                              label: 'Sudah dinilai',
                              icon: Icons.star_rounded,
                            ),
                          ),
                        ],
                      ),
                      if (vm.summaryError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: ErrorView(
                            message: vm.summaryError!,
                            onRetry: vm.load,
                          ),
                        ),
                      if (vm.ratingsError == null) ...[
                        const SizedBox(height: AppSpacing.ms),
                        ExpenseChart(days: vm.dailyExpenses),
                      ],
                      const SizedBox(height: 24),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          const Text(
                            'Penilaian',
                            style: AppTextStyles.headingMedium,
                          ),
                          TextButton(
                            onPressed: _ratings,
                            child: const Text('Lihat semua'),
                          ),
                        ],
                      ),
                      const Text(
                        'Kasih apresiasi untuk pengemudimu.',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      if (vm.ratingsError != null)
                        ErrorView(message: vm.ratingsError!, onRetry: vm.load)
                      else if (vm.previewTrips.isEmpty)
                        const EmptyView(
                          message:
                              'Belum ada perjalanan selesai untuk dinilai.',
                        )
                      else
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: AppSpacing.md,
                              children: [
                                for (final trip in vm.previewTrips)
                                  _DriverRatingCard(
                                    trip: trip,
                                    rating: vm.ratingFor(trip),
                                    onTap: () => vm.ratingFor(trip) == null
                                        ? _rate(trip)
                                        : _ratings(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: widget.onLogout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.icon,
    this.highlighted = false,
  });
  final String value, label;
  final IconData icon;
  final bool highlighted;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: AppDecorations.card.copyWith(
      color: highlighted ? AppColors.brandSubtle : AppColors.surface,
      border: Border.all(
        color: highlighted ? AppColors.brandSubtle : AppColors.border,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                value,
                style: AppTextStyles.headingLarge.copyWith(
                  fontSize: 32,
                  height: 1.1,
                  color: highlighted
                      ? AppColors.brandStrong
                      : AppColors.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: highlighted ? AppColors.surface : AppColors.brandSubtle,
                borderRadius: AppRadius.controlAll,
              ),
              child: Icon(icon, size: 18, color: AppColors.brandStrong),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
        ),
      ],
    ),
  );
}

class _DriverRatingCard extends StatelessWidget {
  const _DriverRatingCard({
    required this.trip,
    required this.rating,
    required this.onTap,
  });
  final RatingTrip trip;
  final TripRating? rating;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final score = rating?.score;
    final tint = score == null ? AppColors.brand : AppColors.successText;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Container(
      key: ValueKey('profile-trip-${trip.id}'),
      width: (188 * scale).clamp(188.0, 270.0),
      decoration: AppDecorations.card,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              Stack(
                alignment: Alignment.topCenter,
                children: [
                  Container(height: 36, color: tint),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: UserAvatar(
                          name: trip.driverName,
                          size: scale > 1.4 ? 60 : 44,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  children: [
                    Text(
                      trip.driverName,
                      style: AppTextStyles.labelLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      trip.dateLabel,
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: AppColors.subtleFill,
                        borderRadius: AppRadius.controlAll,
                      ),
                      child: Column(
                        children: [
                          _stop(
                            trip.origin,
                            Icons.trip_origin,
                            AppColors.routeOrigin,
                          ),
                          const SizedBox(height: 8),
                          _stop(
                            trip.destination,
                            Icons.location_on_rounded,
                            AppColors.routeDestination,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: score == null
                    ? Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: AppColors.brandAction,
                          borderRadius: AppRadius.pill,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 4,
                        ),
                        child: Text(
                          'Nilai pengemudi',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.onBrand,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          const StatusBadge(
                            label: 'Sudah dinilai',
                            tone: StatusTone.success,
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            label: 'Penilaian kamu $score dari 5 bintang',
                            excludeSemantics: true,
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                for (var i = 1; i <= 5; i++)
                                  Icon(
                                    i <= score
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: AppColors.brandStrong,
                                    size: 19,
                                  ),
                                const SizedBox(width: 8),
                                Text(
                                  '$score/5',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stop(String name, IconData icon, Color color) => Row(
    children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
        ),
      ),
    ],
  );
}
