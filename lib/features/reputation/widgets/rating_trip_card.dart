import 'package:praktikum_mobile/shared/maps/widgets/route_endpoints.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';

import 'package:flutter/material.dart';

import '../models/trip_rating.dart';

import 'package:praktikum_mobile/theme/app_colors.dart';

class RatingTripCard extends StatelessWidget {
  const RatingTripCard({super.key, required this.trip, this.footer});
  final RatingTrip trip;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: AppDecorations.card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserAvatar(name: trip.driverName),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.driverName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Pengemudi',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              trip.dateLabel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            StatusBadge(
              label: trip.completed ? 'Selesai' : 'Belum selesai',
              tone: trip.completed ? StatusTone.success : StatusTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 8),
        RouteLocationSummary(
          origin: trip.origin,
          destination: trip.destination,
        ),
        if (footer != null) ...[
          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: footer!),
        ],
      ],
    ),
  );
}
