import 'package:flutter/material.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Membuka kalender "Kapan berangkat?". Mengetuk tanggal langsung memilihnya;
/// `null` bila ditutup tanpa memilih.
Future<DateTime?> showTripDateSheet(
  BuildContext context, {
  required DateTime selected,
  required DateTime today,
  required DateTime lastDate,
}) => showModalBottomSheet<DateTime>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  builder: (_) =>
      TripDateSheet(selected: selected, today: today, lastDate: lastDate),
);

class TripDateSheet extends StatelessWidget {
  const TripDateSheet({
    super.key,
    required this.selected,
    required this.today,
    required this.lastDate,
  });

  final DateTime selected;
  final DateTime today;

  /// Tanggal terakhir yang bisa dipesan (batas yang sama dengan server).
  final DateTime lastDate;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kapan berangkat?',
                    style: AppTextStyles.headingMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Tebengan bisa dipesan sampai '
              '${lastDate.difference(today).inDays} hari ke depan.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      CalendarDatePicker(
        initialDate: selected,
        firstDate: today,
        lastDate: lastDate,
        currentDate: today,
        onDateChanged: (date) => Navigator.pop(context, date),
      ),
    ],
  );
}
