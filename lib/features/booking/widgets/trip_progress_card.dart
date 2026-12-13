import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/features/booking/utils/trip_estimate.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/trip_progress_view_model.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/maps/widgets/open_street_map_view.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_motion.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Perkiraan letak tebengan menurut jadwal: peta, garis kemajuan, dan kapan
/// sampai di titik jemput. Tidak tampil bila jalurnya tidak tersedia.
class TripProgressCard extends StatefulWidget {
  const TripProgressCard({
    super.key,
    required this.booking,
    required this.repository,
  });

  final Booking booking;
  final BookingRepository repository;

  @override
  State<TripProgressCard> createState() => _TripProgressCardState();
}

class _TripProgressCardState extends State<TripProgressCard> {
  late final _viewModel = TripProgressViewModel(
    booking: widget.booking,
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final estimate = _viewModel.estimate;
      if (estimate == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.ms),
        child: Container(
          decoration: AppDecorations.card,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 180, child: _map(estimate)),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _viewModel.headline,
                      style: AppTextStyles.headingMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _viewModel.detail,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    _ProgressLine(
                      progress: estimate.progressAt(_viewModel.now),
                      pickup: estimate.pickupFraction,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          'Cabut ${TripProgressViewModel.clock(estimate.departure)}',
                          style: AppTextStyles.caption,
                        ),
                        Text(
                          'Sampai ± ${TripProgressViewModel.clock(estimate.arrival)}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.ms),
                    const _Disclaimer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _map(TripEstimate estimate) {
    final booking = widget.booking;
    final pickup = _viewModel.pickup;
    final moving =
        _viewModel.phase == TripPhase.toPickup ||
        _viewModel.phase == TripPhase.toDestination;
    return OpenStreetMapView(
      interactive: false,
      geography: RideGeography(
        origin: MapLocation(
          label: booking.origin,
          point: estimate.route.points.first,
        ),
        destination: MapLocation(
          label: booking.destination,
          point: estimate.route.points.last,
        ),
        route: estimate.route,
      ),
      markers: [
        if (pickup != null)
          MapMarker(
            point: pickup,
            label: 'Titik jemputmu',
            icon: Icons.person_rounded,
            color: AppColors.textPrimary,
          ),
        if (moving)
          MapMarker(
            point: estimate.positionAt(_viewModel.now),
            label: 'Perkiraan letak tebengan',
            icon: booking.vehicleType == VehicleKind.motor
                ? Icons.two_wheeler_rounded
                : Icons.directions_car_rounded,
            color: AppColors.brandStrong,
          ),
      ],
    );
  }
}

/// Garis cabut → sampai dengan tanda titik jemput di tengahnya.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress, required this.pickup});

  final double progress;
  final double? pickup;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Perkiraan sudah menempuh ${(progress * 100).round()} persen',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: 20,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.pill,
                ),
              ),
              AnimatedContainer(
                duration: AppMotion.fast,
                height: 6,
                width: width * progress,
                decoration: const BoxDecoration(
                  color: AppColors.brandStrong,
                  borderRadius: AppRadius.pill,
                ),
              ),
              if (pickup != null)
                Positioned(
                  left: ((width - 20) * pickup!).clamp(0, width - 20),
                  child: const CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.textPrimary,
                    child: Icon(
                      Icons.person_rounded,
                      size: 13,
                      color: AppColors.surface,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        Icons.info_outline_rounded,
        size: 16,
        color: AppColors.textSecondary,
      ),
      SizedBox(width: AppSpacing.xs),
      Expanded(
        child: Text(
          'Perkiraan dari jadwal, bukan posisi asli pengemudi. Bisa meleset '
          'kalau macet atau berangkat telat.',
          style: AppTextStyles.caption,
        ),
      ),
    ],
  );
}
