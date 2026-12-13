import 'package:flutter/material.dart';
import 'package:praktikum_mobile/shared/widgets/si_titik.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Ajakan singkat dengan maskot bersama, khusus alur apresiasi pengemudi.
class ReputationIntro extends StatelessWidget {
  const ReputationIntro({
    super.key,
    required this.title,
    required this.message,
  });
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: const BoxDecoration(
      color: AppColors.brandSubtle,
      borderRadius: AppRadius.mdAll,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.headingMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const SiTitik(
          mood: SiTitikMood.happy,
          motion: SiTitikMotion.none,
          size: 48,
        ),
      ],
    ),
  );
}
