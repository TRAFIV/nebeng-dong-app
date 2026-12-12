import 'package:flutter/material.dart';

import 'package:praktikum_mobile/shared/viewmodels/passenger_shell_view_model.dart';
import 'package:praktikum_mobile/shared/widgets/passenger_shell_scope.dart';
import 'package:praktikum_mobile/core/di/cost_repository_scope.dart';
import 'package:praktikum_mobile/features/costs/widgets/cost_badges.dart';
import 'package:praktikum_mobile/features/costs/data/cost_repository.dart';
import 'package:praktikum_mobile/features/costs/data/local_cost_repository.dart';
import 'package:praktikum_mobile/features/costs/models/cost_share.dart';
import 'package:praktikum_mobile/shared/utils/trip_date_format.dart';
import 'package:praktikum_mobile/features/costs/viewmodels/cost_history_view_model.dart';
import 'package:praktikum_mobile/features/costs/widgets/cost_share_card.dart';
import 'package:praktikum_mobile/routes/app_routes.dart';
import 'package:praktikum_mobile/shared/widgets/info_tile.dart';
import 'package:praktikum_mobile/shared/widgets/section_header.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Layar Ongkos: Riwayat Ongkos pribadi (FR-12) dan estimasi perjalanan
/// yang akan datang.
class CostHistoryScreen extends StatefulWidget {
  const CostHistoryScreen({
    super.key,
    this.repository,
    this.simulateError = false,
  });

  final CostRepository? repository;
  final bool simulateError;

  @override
  State<CostHistoryScreen> createState() => _CostHistoryScreenState();
}

class _CostHistoryScreenState extends State<CostHistoryScreen> {
  late CostRepository _repository;
  late CostHistoryViewModel _viewModel;
  bool _ownsRepository = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final borrowed = widget.repository ?? CostRepositoryScope.maybeOf(context);
    _ownsRepository = borrowed == null;
    _repository = borrowed ?? LocalCostRepository();
    _viewModel = CostHistoryViewModel(
      repository: _repository,
      simulateError: widget.simulateError,
    );
    _initialized = true;
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    if (_ownsRepository) _repository.dispose();
    super.dispose();
  }

  void _openDetail(CostShare share) {
    Navigator.pushNamed(context, AppRoutes.costDetail, arguments: share.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => switch (_viewModel.status) {
            CostViewStatus.loading => const LoadingView(
              message: 'Ngitung ongkosmu dulu...',
            ),
            CostViewStatus.error => ErrorView(
              message: _viewModel.errorMessage,
              onRetry: _viewModel.load,
            ),
            CostViewStatus.success => RefreshIndicator(
              onRefresh: _viewModel.load,
              child: _buildContent(),
            ),
          },
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_viewModel.isEmpty) {
      // AlwaysScrollable supaya tarik untuk muat ulang tetap jalan saat
      // kontennya sendiri tidak memenuhi tinggi layar.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: EmptyView(
              message: 'Belum ada ongkos. Nebeng dulu, yuk!',
              actionLabel: 'Cari tebengan',
              onAction: PassengerShellScope.maybeOf(context) == null
                  ? null
                  : () =>
                        PassengerShellScope.openTab(context, PassengerTab.cari),
            ),
          ),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      children: [
        Text('Ongkos', style: AppTextStyles.headingLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Pantau ongkos dan status pembayaranmu di sini.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_viewModel.history.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: InfoTile(
                  label: 'Sudah lunas',
                  value: '${_viewModel.confirmedCount} tebengan',
                  positive: true,
                  icon: Icons.check_circle_outline,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: InfoTile(
                  label: 'Belum lunas',
                  value: '${_viewModel.unconfirmedCount} tebengan',
                  icon: Icons.schedule_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (_viewModel.upcoming.isNotEmpty) ...[
          const SectionHeader(title: 'Perjalanan berikutnya'),
          const SizedBox(height: AppSpacing.sm),
          for (final share in _viewModel.upcoming) ...[
            CostShareCard(share: share, onTap: () => _openDetail(share)),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
        const SectionHeader(title: 'Riwayat ongkos'),
        const SizedBox(height: AppSpacing.sm),
        if (_viewModel.history.isEmpty)
          Text(
            'Belum ada perjalanan yang selesai.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          for (final (index, share) in _viewModel.history.indexed) ...[
            _HistoryTripTile(
              share: share,
              highlighted:
                  index == 0 && share.paymentStatus != PaymentStatus.confirmed,
              onTap: () => _openDetail(share),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

/// Satu baris Riwayat Ongkos: tanggal + status pembayaran, rute, lalu bagian
/// yang dibayar penumpang (total serombongan hanya keterangan).
class _HistoryTripTile extends StatelessWidget {
  const _HistoryTripTile({
    required this.share,
    required this.highlighted,
    required this.onTap,
  });

  final CostShare share;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final secondary = AppTextStyles.bodyMedium.copyWith(
      color: AppColors.textSecondary,
    );
    // BoxDecoration menolak border tebal berbeda per sisi saat punya
    // borderRadius; aksen oranye kiri digambar terpisah lewat Stack+Clip.
    return ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: DecoratedBox(
        decoration: AppDecorations.card,
        child: Stack(
          children: [
            if (highlighted)
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3,
                child: ColoredBox(color: AppColors.brand),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    highlighted ? AppSpacing.md + 2 : AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatTripDate(share.tripDate),
                              style: secondary,
                            ),
                          ),
                          PaymentStatusBadge(status: share.paymentStatus),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${share.origin} → ${share.destination}',
                        style: secondary,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: fareText(share),
                              style: AppTextStyles.labelLarge,
                            ),
                            if (tripTotalText(share) case final total?)
                              TextSpan(text: '  $total', style: secondary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
