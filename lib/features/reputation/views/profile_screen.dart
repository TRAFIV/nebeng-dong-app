import '../widgets/profile_masthead.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

import '../models/trip_rating.dart';
import 'rating_screen.dart';

import 'package:praktikum_mobile/shared/utils/rupiah_format.dart';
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
    await vm.load();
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
      final recap = vm.summary;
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
                    child: ColoredBox(color: AppColors.brand),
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
                      if (vm.repository.isSimulation) ...[
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge(
                            label: 'Data latihan',
                            tone: StatusTone.warning,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Text('Statistik', style: AppTextStyles.title),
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
                      if (recap != null && !vm.repository.isSimulation) ...[
                        const SizedBox(height: 12),
                        Container(
                          decoration: AppDecorations.card,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total ongkos perjalanan: ${formatRupiah(recap.totalTripFare)}',
                                style: AppTextStyles.labelLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                recap.confirmedPaid == null
                                    ? 'Rekap pembayaran belum tersedia.'
                                    : 'Pembayaran terkonfirmasi: ${formatRupiah(recap.confirmedPaid!)}',
                                style: AppTextStyles.caption,
                              ),
                              const Text(
                                'Total ongkos bukan berarti sudah lunas.',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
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
                        for (final trip in vm.previewTrips) ...[
                          _DriverRatingCard(
                            trip: trip,
                            rating: vm.ratingFor(trip),
                            onTap: () => vm.ratingFor(trip) == null
                                ? _rate(trip)
                                : _ratings(),
                          ),
                          const SizedBox(height: 12),
                        ],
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
  Widget build(BuildContext context) => Container(
    key: ValueKey('profile-trip-${trip.id}'),
    decoration: AppDecorations.card,
    child: Material(
      color: Colors.transparent,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(name: trip.driverName, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(trip.driverName, style: AppTextStyles.title),
                        const SizedBox(height: 4),
                        Text(trip.dateLabel, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    rating == null
                        ? Icons.star_outline_rounded
                        : Icons.star_rounded,
                    color: AppColors.brand,
                    size: 22,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.subtleFill,
                  borderRadius: AppRadius.controlAll,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.route_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${trip.origin} → ${trip.destination}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: rating == null
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.brandAction,
                        borderRadius: AppRadius.controlAll,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.onBrand,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nilai pengemudi',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.onBrand,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.onBrand,
                            size: 18,
                          ),
                        ],
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.successSubtle,
                        borderRadius: AppRadius.controlAll,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const StatusBadge(
                            label: 'Sudah dinilai',
                            tone: StatusTone.success,
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            label:
                                'Penilaian kamu ${rating!.score} dari 5 bintang',
                            child: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                for (var i = 1; i <= 5; i++)
                                  Icon(
                                    i <= rating!.score
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: AppColors.brandStrong,
                                    size: 20,
                                  ),
                                const SizedBox(width: 4),
                                Text(
                                  '${rating!.score}/5',
                                  style: AppTextStyles.labelLarge,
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
      ),
    ),
  );
}
