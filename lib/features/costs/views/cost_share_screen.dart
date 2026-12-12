import 'package:flutter/material.dart';

import 'package:praktikum_mobile/core/di/cost_repository_scope.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';
import 'package:praktikum_mobile/shared/utils/trip_date_format.dart';
import 'package:praktikum_mobile/features/costs/viewmodels/cost_share_view_model.dart';
import 'package:praktikum_mobile/features/costs/widgets/cost_badges.dart';
import 'package:praktikum_mobile/features/costs/widgets/cost_share_card.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Ongkos satu perjalanan (FR-09, FR-10, FR-11): rincian, total vs bagian
/// per penumpang, deklarasi "Sudah bayar" dan konfirmasi dua arah.
///
/// Rincian Ongkos dan Status Pembayaran digabung menjadi satu layar karena
/// isinya hampir sama (rute, ongkos, pengemudi) — usulan Mikail saat
/// integrasi server, 10 Desember 2026. Tata letak dan salinan mengikuti
/// revisi Figma Shiddiq (11 Desember 2026), dengan "Bagian tiap penumpang"
/// disederhanakan jadi "Kamu" saja — API cuma mengirim ongkos milik sendiri,
/// bukan data penumpang lain.
class CostShareScreen extends StatefulWidget {
  const CostShareScreen({
    super.key,
    required this.costShareId,
    this.repository,
  });

  final String costShareId;
  final CostRepository? repository;

  @override
  State<CostShareScreen> createState() => _CostShareScreenState();
}

class _CostShareScreenState extends State<CostShareScreen> {
  late CostRepository _repository;
  late CostShareViewModel _viewModel;
  bool _ownsRepository = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final borrowed = widget.repository ?? CostRepositoryScope.maybeOf(context);
    _ownsRepository = borrowed == null;
    _repository = borrowed ?? LocalCostRepository();
    _viewModel = CostShareViewModel(
      repository: _repository,
      costShareId: widget.costShareId,
    )..load();
    _initialized = true;
  }

  @override
  void dispose() {
    _viewModel.dispose();
    if (_ownsRepository) _repository.dispose();
    super.dispose();
  }

  Future<void> _confirmAndDeclare(CostShare share) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Udah bayar?'),
        content: Text(
          'Kamu udah bayar ${fareText(share)} ke ${share.driverName} di luar '
          'aplikasi? Laporanmu nanti dicek dulu sama penyedia/admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Belum'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Iya, Udah'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await _viewModel.declarePayment();
    if (!mounted || !success) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sip! Pembayaranmu dilaporin, tunggu konfirmasi ya.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Rincian Ongkos')),
        bottomNavigationBar: _buildBottomBar(_viewModel.share),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final share = _viewModel.share;
              if (share == null && _viewModel.isLoading) {
                return const LoadingView();
              }
              if (share == null && _viewModel.loadError != null) {
                return ErrorView(
                  message: _viewModel.loadError!,
                  onRetry: _viewModel.load,
                );
              }
              if (share == null) {
                return const EmptyView(
                  message: 'Rincian ongkos ini nggak ketemu.',
                  icon: Icons.search_off,
                );
              }
              return _buildContent(share);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(CostShare share) {
    final secondary = AppTextStyles.bodyMedium.copyWith(
      color: AppColors.textSecondary,
    );
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: AppDecorations.card,
          child: Stack(
            children: [
              Positioned(
                right: -24,
                bottom: -24,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.successSubtle.withValues(alpha: 0.6),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.brandSubtle,
                      child: const Icon(
                        Icons.alt_route,
                        color: AppColors.brandStrong,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatTripDate(share.tripDate),
                            style: secondary,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(share.origin, style: AppTextStyles.labelLarge),
                          const _RouteDotDivider(),
                          Text(
                            share.destination,
                            style: AppTextStyles.labelLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Pengemudi: ${share.driverName}',
                            style: secondary,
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
        const SizedBox(height: AppSpacing.md),
        _AmountCard(share: share),
        const SizedBox(height: AppSpacing.lg),
        Text('Konfirmasi dua arah', style: AppTextStyles.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        _TwoWayConfirmation(status: share.paymentStatus),
        const SizedBox(height: AppSpacing.md),
        _StatusInfoBanner(
          message: _statusExplanation(share),
          tone: share.paymentStatus == PaymentStatus.confirmed
              ? StatusTone.success
              : StatusTone.brand,
        ),
      ],
    );
  }

  /// Tombol lapor bayar menempel di bawah, jadi langsung terlihat tanpa
  /// menggulir. Setelah dilaporkan tidak ada lagi yang perlu ditekan.
  Widget? _buildBottomBar(CostShare? share) {
    if (share == null || share.paymentStatus != PaymentStatus.unreported) {
      return null;
    }
    final blocker = _viewModel.declareBlocker;
    final error = _viewModel.declareError;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) ...[
                ErrorBanner(message: error),
                const SizedBox(height: AppSpacing.sm),
              ] else if (blocker != null) ...[
                Text(
                  blocker,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton(
                label: _viewModel.isSubmitting
                    ? 'Lagi dilaporin...'
                    : 'Udah Bayar!',
                onPressed: _viewModel.canDeclare
                    ? () => _confirmAndDeclare(share)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusExplanation(CostShare share) {
    switch (share.paymentStatus) {
      case PaymentStatus.unreported:
        return 'Status jadi Lunas kalau kamu dan pengemudi sudah sama-sama '
            'konfirmasi. Pembayaran tetap langsung ke pengemudi.';
      case PaymentStatus.pendingConfirmation:
        final declaredAt = share.declaredAt;
        final when = declaredAt == null
            ? ''
            : ' (dilaporin ${formatTripDate(declaredAt)})';
        return 'Laporanmu udah masuk$when. Status jadi Lunas kalau '
            'pengemudinya juga sudah konfirmasi.';
      case PaymentStatus.confirmed:
        return 'Pembayaran beres! Status perjalanan sudah diperbarui.';
    }
  }
}

/// Yang harus dibayar penumpang, paling menonjol di layar. Total serombongan
/// hanya keterangan supaya tidak dikira tagihannya.
class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.share});

  final CostShare share;

  @override
  Widget build(BuildContext context) {
    final total = tripTotalText(share);
    final paid = share.paymentStatus == PaymentStatus.confirmed;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: paid ? AppColors.successSubtle : AppColors.brandSubtle,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                paid ? 'Sudah kamu bayar' : 'Yang kamu bayar',
                style: AppTextStyles.labelLarge,
              ),
              PaymentStatusBadge(status: share.paymentStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          // Nominal tidak boleh patah di tengah angka saat teks diperbesar.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              fareText(share),
              maxLines: 1,
              style: AppTextStyles.headingLarge.copyWith(
                color: paid ? AppColors.successText : AppColors.brandStrong,
              ),
            ),
          ),
          if (total != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Satu rombongan: $total.', style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }
}

/// Garis titik-titik vertikal antara asal dan tujuan di kartu perjalanan.
class _RouteDotDivider extends StatelessWidget {
  const _RouteDotDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Container(
                width: 3,
                height: 3,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.border,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bar info berwarna dengan ikon, dipakai untuk penjelasan status
/// pembayaran (tenang/brand) dan konfirmasi selesai (hijau/success).
class _StatusInfoBanner extends StatelessWidget {
  const _StatusInfoBanner({required this.message, required this.tone});

  final String message;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (tone) {
      StatusTone.success => (
        AppColors.successSubtle,
        AppColors.successText,
        Icons.check_circle_outline,
      ),
      _ => (AppColors.brandSubtle, AppColors.brandStrong, Icons.error_outline),
    };
    final parts = message.split('Lunas');
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: parts.length > 1
                ? Text.rich(
                    TextSpan(
                      style: AppTextStyles.bodyMedium,
                      children: [
                        TextSpan(text: parts.first),
                        const TextSpan(
                          text: 'Lunas',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(text: parts.sublist(1).join('Lunas')),
                      ],
                    ),
                  )
                : Text(message, style: AppTextStyles.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Dua langkah konfirmasi (FR-11): kamu lapor bayar, lalu driver/admin
/// mengonfirmasi penerimaan. "Lunas" tercapai saat keduanya selesai.
class _TwoWayConfirmation extends StatelessWidget {
  const _TwoWayConfirmation({required this.status});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final passengerDone = status != PaymentStatus.unreported;
    final driverDone = status == PaymentStatus.confirmed;
    return Column(
      children: [
        _ConfirmationStep(
          index: 1,
          title: 'Kamu sudah bayar',
          subtitle: 'Tandai kalau sudah bayar ke pengemudi',
          done: passengerDone,
          badgeLabel: passengerDone ? 'Udah bayar' : 'Giliran kamu',
          badgeTone: passengerDone ? StatusTone.success : StatusTone.brand,
        ),
        const SizedBox(height: AppSpacing.sm),
        _ConfirmationStep(
          index: 2,
          title: 'Pengemudi sudah terima',
          subtitle: driverDone
              ? 'Pengemudi udah konfirmasi terima'
              : 'Menunggu konfirmasi pengemudi',
          done: driverDone,
          badgeLabel: driverDone ? 'Selesai' : 'Menunggu',
          badgeTone: driverDone ? StatusTone.success : StatusTone.neutral,
        ),
      ],
    );
  }
}

class _ConfirmationStep extends StatelessWidget {
  const _ConfirmationStep({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.badgeLabel,
    required this.badgeTone,
  });

  final int index;
  final String title;
  final String subtitle;
  final bool done;
  final String badgeLabel;
  final StatusTone badgeTone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title, $subtitle, $badgeLabel',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppDecorations.card,
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: done
                  ? AppColors.successSubtle
                  : AppColors.subtleFill,
              child: done
                  ? Icon(Icons.check, size: 16, color: AppColors.successText)
                  : Text('$index', style: AppTextStyles.labelLarge),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.labelLarge),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StatusBadge(label: badgeLabel, tone: badgeTone),
          ],
        ),
      ),
    );
  }
}
