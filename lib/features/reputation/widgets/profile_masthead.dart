import 'package:flutter/material.dart';
import 'package:praktikum_mobile/shared/widgets/si_titik.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

class ProfileMasthead extends StatelessWidget {
  const ProfileMasthead({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.brandStrong, AppColors.brand],
      ),
    ),
    child: CustomPaint(
      painter: const _JourneyLines(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 24,
          20,
          28,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CERITA PERJALANANMU',
                    style: AppTextStyles.overline.copyWith(
                      color: AppColors.onBrand.withValues(alpha: 0.8),
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Profil & Rekap',
                    style: AppTextStyles.headingLarge.copyWith(
                      color: AppColors.onBrand,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Searah. Bareng. Berkesan.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onBrand,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const SiTitik(
              onBrand: true,
              mood: SiTitikMood.happy,
              motion: SiTitikMotion.none,
              size: 56,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Motif perjalanan dekoratif; tidak menggambarkan rute atau statistik nyata.
class _JourneyLines extends CustomPainter {
  const _JourneyLines();
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.onBrand.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..moveTo(size.width * .66, -16)
      ..cubicTo(
        size.width * .96,
        10,
        size.width * .48,
        size.height * .9,
        size.width + 16,
        size.height * .76,
      );
    canvas.drawPath(path, line);
    canvas.drawCircle(Offset(size.width * .87, size.height * .45), 52, line);
    canvas.drawCircle(Offset(size.width * .87, size.height * .45), 68, line);
    canvas.drawCircle(
      Offset(size.width * .66, 12),
      4,
      Paint()..color = AppColors.onBrand.withValues(alpha: .3),
    );
  }

  @override
  bool shouldRepaint(_JourneyLines oldDelegate) => false;
}
