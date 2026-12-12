import 'package:flutter/material.dart';

import 'package:praktikum_mobile/shared/viewmodels/passenger_shell_view_model.dart';
import 'package:praktikum_mobile/shared/widgets/passenger_shell_scope.dart';
import 'package:praktikum_mobile/core/di/booking_repository_scope.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/pesanan_saya_view_model.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/maps/widgets/route_endpoints.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/widgets/section_header.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Layar Pesanan Saya: daftar pesanan aktif dan riwayat pesanan (FR-05, FR-07).
///
/// Dapat menerima [initialRide] sebagai argumen untuk langsung membuka form
/// Ajukan Tebengan setelah frame pertama dirender.
class PesananSayaScreen extends StatefulWidget {
  const PesananSayaScreen({super.key, this.repository, this.initialRide});

  final BookingRepository? repository;

  /// Tebengan yang ingin diajukan. Jika ada, layar langsung membuka
  /// AjukanTebengan saat pertama kali dimuat.
  final Ride? initialRide;

  @override
  State<PesananSayaScreen> createState() => _PesananSayaScreenState();
}

class _PesananSayaScreenState extends State<PesananSayaScreen> {
  late BookingRepository _repository;
  late PesananSayaViewModel _viewModel;
  bool _initialized = false;
  bool _ownsRepository = false;
  bool _isNavigating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final scoped = BookingRepositoryScope.maybeOf(context);
    final candidate = widget.repository ?? scoped;
    _ownsRepository = candidate == null;
    _repository = candidate ?? LocalBookingRepository();
    _viewModel = PesananSayaViewModel(repository: _repository);
    _initialized = true;
    _viewModel.load();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialRide != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ajukanTebengan(widget.initialRide!);
      });
    }
  }

  @override
  void dispose() {
    if (_initialized) {
      _viewModel.dispose();
      if (_ownsRepository) _repository.dispose();
    }
    super.dispose();
  }

  Future<void> _ajukanTebengan(Ride ride) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final result = await Navigator.pushNamed<Booking>(
        context,
        AppRoutes.ajukanTebengan,
        arguments: ride,
      );

      if (!mounted) return;

      if (result != null) {
        _viewModel.markNewBooking(result.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permintaan terkirim! Tunggu kabar ya.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        _isNavigating = false;
      }
    }
  }

  void _openDetail(Booking booking) {
    Navigator.pushNamed(context, AppRoutes.detailPesanan, arguments: booking);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    if (_viewModel.isLoading) {
      return const LoadingView(message: 'Memuat pesanan...');
    }

    if (_viewModel.errorMessage != null && _viewModel.isEmpty) {
      return ErrorView(
        message: _viewModel.errorMessage!,
        onRetry: _viewModel.load,
      );
    }

    if (_viewModel.isEmpty) {
      return RefreshIndicator(
        onRefresh: _viewModel.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          children: [
            Text('Pesanan Saya', style: AppTextStyles.headingLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pantau permintaan nebengmu di sini.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.55,
              child: EmptyView(
                message: 'Belum ada pesanan. Cari tebengan dulu, yuk!',
                actionLabel: 'Cari tebengan',
                onAction: PassengerShellScope.maybeOf(context) == null
                    ? null
                    : () => PassengerShellScope.openTab(
                        context,
                        PassengerTab.cari,
                      ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _viewModel.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        children: [
          Text('Pesanan Saya', style: AppTextStyles.headingLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pantau permintaan nebengmu di sini.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (_viewModel.isSimulation) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Data latihan · bukan pesanan nyata',
              style: AppTextStyles.caption,
            ),
          ],
          if (_viewModel.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            ErrorBanner(message: _viewModel.errorMessage!),
          ],
          const SizedBox(height: AppSpacing.lg),

          // Section 1: Pesanan Aktif
          const SectionHeader(title: 'Pesanan Aktif'),
          const SizedBox(height: AppSpacing.sm),
          if (!_viewModel.hasActiveBookings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'Belum ada pesanan aktif.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (final booking in _viewModel.activeBookings) ...[
              _BookingCard(
                booking: booking,
                isNew: _viewModel.isNew(booking.id),
                onTap: () => _openDetail(booking),
              ),
              const SizedBox(height: AppSpacing.ms),
            ],

          const SizedBox(height: AppSpacing.md),

          // Section 2: Riwayat Pesanan
          const SectionHeader(title: 'Riwayat Pesanan'),
          const SizedBox(height: AppSpacing.sm),
          if (!_viewModel.hasPastBookings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'Belum ada riwayat pesanan.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (final booking in _viewModel.pastBookings) ...[
              _BookingCard(
                booking: booking,
                isNew: false,
                onTap: () => _openDetail(booking),
              ),
              const SizedBox(height: AppSpacing.ms),
            ],
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.onTap,
    this.isNew = false,
  });

  final Booking booking;
  final VoidCallback onTap;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(name: booking.driverName, size: 40),
                  const SizedBox(width: AppSpacing.ms),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.driverName,
                          style: AppTextStyles.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          booking.schedule,
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      if (isNew)
                        const StatusBadge(
                          label: 'Baru',
                          tone: StatusTone.brand,
                        ),
                      StatusBadge(
                        label: booking.isTripCompleted
                            ? booking.tripStatus.label
                            : booking.status.label,
                        tone: booking.isTripCompleted
                            ? StatusTone.success
                            : booking.status.tone,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.ms),
              RouteLocationSummary(
                origin: booking.origin,
                destination: booking.destination,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(
                    Icons.my_location_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      booking.pickupLocation,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
