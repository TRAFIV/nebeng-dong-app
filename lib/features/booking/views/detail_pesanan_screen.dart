import 'package:flutter/material.dart';

import 'package:praktikum_mobile/features/reputation/models/trip_rating.dart';
import 'package:praktikum_mobile/core/di/booking_repository_scope.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/widgets/trip_progress_card.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/detail_pesanan_view_model.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/utils/driver_stats.dart';
import 'package:praktikum_mobile/shared/maps/widgets/route_endpoints.dart';
import 'package:praktikum_mobile/shared/utils/rupiah_format.dart';
import 'package:praktikum_mobile/shared/viewmodels/passenger_shell_view_model.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/shared/widgets/passenger_shell_scope.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Layar Detail Pesanan: status terkini, rincian rute & titik jemput,
/// linimasa, aksi pembatalan, serta tautan ke Ongkos/Rating saat selesai
/// (FR-05, FR-07, FR-08, keputusan #15).
class DetailPesananScreen extends StatefulWidget {
  const DetailPesananScreen({
    super.key,
    required this.booking,
    this.repository,
  });

  final Booking booking;
  final BookingRepository? repository;

  @override
  State<DetailPesananScreen> createState() => _DetailPesananScreenState();
}

class _DetailPesananScreenState extends State<DetailPesananScreen> {
  late BookingRepository _repository;
  late DetailPesananViewModel _viewModel;
  bool _initialized = false;
  bool _ownsRepository = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final scoped = BookingRepositoryScope.maybeOf(context);
    final candidate = widget.repository ?? scoped;
    _ownsRepository = candidate == null;
    _repository = candidate ?? LocalBookingRepository();
    _viewModel = DetailPesananViewModel(
      booking: widget.booking,
      repository: _repository,
    )..refresh();
    _initialized = true;
  }

  @override
  void dispose() {
    if (_initialized) {
      _viewModel.dispose();
      if (_ownsRepository) _repository.dispose();
    }
    super.dispose();
  }

  Future<void> _showCancelConfirmation() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.pill,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Yakin mau batalin pesanan ini?',
                style: AppTextStyles.headingMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Kalau dibatalin, kursimu dilepas buat penumpang lain.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Ya, Batalkan Pesanan',
                variant: AppButtonVariant.primary,
                onPressed: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Nggak Jadi',
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final success = await _viewModel.cancelBooking();
    if (!mounted) return;

    if (success) {
      // Ongkos dan perjalanan dari pesanan ini ikut hilang di server.
      PassengerShellScope.maybeOf(context)
          ?.refresh(const [PassengerTab.ongkos, PassengerTab.profil]);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan berhasil dibatalkan.')),
      );
    } else if (_viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_viewModel.errorMessage!)));
    }
  }

  void _openCostDetail(String costShareId) {
    Navigator.pushNamed(context, AppRoutes.costDetail, arguments: costShareId);
  }

  /// Langsung ke form bintang perjalanan ini. Data latihan tidak punya
  /// perjalanan yang sama di modul Penilaian, jadi dibuka lewat tab Profil.
  Future<void> _openRating(Booking booking) async {
    if (_viewModel.repository.isSimulation) {
      if (PassengerShellScope.openTab(context, PassengerTab.profil)) return;
      await Navigator.pushNamed(context, AppRoutes.profil);
      return;
    }
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.nilaiPengemudi,
      arguments: RatingTrip(
        id: booking.tripId!,
        // Pemilik dan pengemudinya ditentukan server dari ID perjalanan.
        driverId: '',
        passengerId: '',
        driverName: booking.driverName,
        origin: booking.origin,
        destination: booking.destination,
        dateLabel: booking.schedule,
      ),
    );
    if (!mounted || result is! TripRating) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Penilaian ${result.score}/5 tersimpan. Makasih!'),
      ),
    );
    PassengerShellScope.maybeOf(context)?.refresh(const [PassengerTab.profil]);
    await _viewModel.refresh();
  }

  void _backToHome() {
    if (PassengerShellScope.openTab(context, PassengerTab.cari)) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.home,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final booking = _viewModel.booking;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            title: const Text('Detail Pesanan'),
            shape: const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _viewModel.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _StatusBannerCard(booking: booking),
                  const SizedBox(height: AppSpacing.ms),
                  // Diterima dan belum selesai: perkiraan letak tebengannya.
                  if (booking.status == BookingStatus.diterima &&
                      !booking.isTripCompleted)
                    TripProgressCard(
                      key: ValueKey('perkiraan-${booking.id}'),
                      booking: booking,
                      repository: _repository,
                    ),
                  _DriverTripCard(booking: booking),
                  const SizedBox(height: AppSpacing.ms),
                  _TimelineCard(booking: booking),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(
                      booking.canCancel
                          ? 'Pesanan ini masih bisa dibatalkan.'
                          : booking.isOnTheWay
                          ? 'Tebenganmu sudah berangkat. Ongkos dan penilaian '
                                'muncul setelah perjalanannya selesai.'
                          : booking.isTripCompleted
                          ? 'Perjalanan sudah selesai.'
                          : 'Pesanan ini nggak bisa dibatalkan lagi.',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _buildBottomBar(booking),
        );
      },
    );
  }

  Widget? _buildBottomBar(Booking booking) {
    // Sedang jalan: belum ada yang bisa dilakukan penumpang.
    if (booking.isOnTheWay) return null;
    Widget content;
    if (booking.canViewCost || booking.canRateDriver || booking.isRated) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (booking.canViewCost)
            AppButton(
              label: 'Lihat ongkos',
              icon: Icons.payments_outlined,
              variant: AppButtonVariant.primary,
              onPressed: () => _openCostDetail(booking.costShareId!),
            ),
          if (booking.canViewCost && (booking.canRateDriver || booking.isRated))
            const SizedBox(height: AppSpacing.sm),
          if (booking.isRated)
            Center(
              child: StatusBadge(
                label: 'Sudah kamu nilai ${booking.ratingScore}/5',
                tone: StatusTone.success,
                icon: Icons.star_rounded,
              ),
            ),
          if (booking.canRateDriver)
            AppButton(
              label: 'Nilai pengemudi',
              icon: Icons.star_outline_rounded,
              variant: booking.canViewCost
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.primary,
              onPressed: () => _openRating(booking),
            ),
        ],
      );
    } else if (booking.canCancel) {
      content = AppButton(
        label: _viewModel.isCancelling ? 'Membatalkan...' : 'Batalkan Pesanan',
        variant: AppButtonVariant.secondary,
        onPressed: _viewModel.isCancelling ? null : _showCancelConfirmation,
      );
    } else {
      content = AppButton(
        label: 'Cariin Tebengan Lain!',
        variant: AppButtonVariant.primary,
        onPressed: _backToHome,
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: content,
        ),
      ),
    );
  }
}

class _StatusBannerCard extends StatelessWidget {
  const _StatusBannerCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = booking.isTripCompleted
        ? (
            'Perjalanan selesai!',
            'Terima kasih udah nebeng bareng. Cek ongkos atau beri penilaian, ya.',
          )
        : booking.isOnTheWay
        ? (
            'Tebenganmu berangkat',
            'Menurut jadwal, ${booking.driverName} sudah jalan sejak jam '
                '${booking.departureTime}.',
          )
        : switch (booking.status) {
            BookingStatus.diterima => (
              'Yey, kamu dapet kursi!',
              'Pesananmu udah diterima. Siap-siap di titik jemput ya.',
            ),
            BookingStatus.menunggu => (
              'Menunggu konfirmasi...',
              'Permintaanmu sedang dicek. Pantau terus di sini ya.',
            ),
            BookingStatus.ditolak => (
              'Yah, belum rezeki',
              'Pesananmu belum bisa diterima kali ini. Coba cari tebengan lain, ya.',
            ),
            BookingStatus.dibatalkan => (
              'Pesanan dibatalkan',
              'Kursimu udah dilepas. Mau cari tebengan lain?',
            ),
          };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: booking.displayStatus.$1,
                tone: booking.displayStatus.$2,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  booking.updatedAtLabel.isEmpty ? '-' : booking.updatedAtLabel,
                  style: AppTextStyles.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: AppTextStyles.headingMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverTripCard extends StatelessWidget {
  const _DriverTripCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final hasPin = booking.pickupLat != null && booking.pickupLng != null;
    final fareText = booking.farePerPerson > 0
        ? formatRupiah(booking.farePerPerson)
        : 'Belum diatur';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(name: booking.driverName, size: 44),
              const SizedBox(width: AppSpacing.ms),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(booking.driverName, style: AppTextStyles.title),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: AppColors.accentWarm,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            formatDriverStats(
                              booking.driverRating,
                              booking.driverTripCount,
                            ),
                            style: AppTextStyles.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (booking.vehicleType != null)
                StatusBadge(
                  label: booking.vehicleType!.label,
                  tone: StatusTone.neutral,
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.ms),
            child: Divider(height: 1, color: AppColors.border),
          ),
          RouteLocationSummary(
            origin: booking.origin,
            destination: booking.destination,
          ),
          const SizedBox(height: AppSpacing.ms),
          _InfoRow(icon: Icons.calendar_today_rounded, text: booking.schedule),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.my_location_rounded,
            text: hasPin
                ? '${booking.pickupLocation} (Pin peta tersimpan)'
                : booking.pickupLocation,
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.payments_outlined,
            text: 'Ongkos: $fareText · ${booking.seats} kursi',
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.notes_rounded,
            text: 'Catatan: ${booking.note ?? 'Tidak ada catatan'}',
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
      ],
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final timeline = booking.timeline;
    final decisionLabel = switch (booking.status) {
      BookingStatus.diterima => 'Pesanan diterima',
      BookingStatus.ditolak => 'Pesanan ditolak',
      BookingStatus.dibatalkan =>
        timeline.decisionTime != null ? 'Pesanan diterima' : 'Keputusan',
      BookingStatus.menunggu => 'Menunggu keputusan',
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Linimasa', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          _TimelineStep(
            title: 'Permintaan dikirim',
            time: timeline.requestSentTime.isEmpty
                ? '-'
                : timeline.requestSentTime,
            isDone: true,
            isLast: false,
          ),
          _TimelineStep(
            title: decisionLabel,
            time: timeline.decisionTime ?? '-',
            isDone: timeline.decisionTime != null,
            isLast: booking.status != BookingStatus.dibatalkan,
          ),
          if (booking.status == BookingStatus.dibatalkan)
            _TimelineStep(
              title: 'Pesanan dibatalkan',
              time: timeline.cancelledTime ?? '-',
              isDone: true,
              isLast: true,
            ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.time,
    required this.isDone,
    required this.isLast,
  });

  final String title;
  final String time;
  final bool isDone;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final dotColor = isDone ? AppColors.accent : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                    border: Border.all(
                      color: isDone
                          ? AppColors.successSubtle
                          : AppColors.background,
                      width: 3,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: isDone ? FontWeight.w600 : FontWeight.w500,
                        color: isDone
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(time, style: AppTextStyles.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
