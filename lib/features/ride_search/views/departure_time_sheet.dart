import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/ride_search/utils/departure_time_input.dart';
import 'package:praktikum_mobile/features/ride_search/utils/ride_search_matcher.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/shared/widgets/app_text_field.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Hasil lembar jam; [minute] `null` berarti "Semua jam".
typedef DepartureTimeChoice = ({int? minute});

/// Membuka pilihan jam berangkat: diketik sendiri atau diketuk dari daftar.
/// Mengembalikan `null` bila ditutup tanpa memilih.
Future<DepartureTimeChoice?> showDepartureTimeSheet(
  BuildContext context, {
  int? selected,
}) => showModalBottomSheet<DepartureTimeChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  builder: (_) => DepartureTimeSheet(selected: selected),
);

class DepartureTimeSheet extends StatefulWidget {
  const DepartureTimeSheet({super.key, this.selected});

  /// Jam yang sedang dipakai (menit-dalam-hari); `null` = semua jam.
  final int? selected;

  @override
  State<DepartureTimeSheet> createState() => _DepartureTimeSheetState();
}

class _DepartureTimeSheetState extends State<DepartureTimeSheet> {
  final _formKey = GlobalKey<FormState>();

  // Mulai kosong: jam yang sedang dipakai sudah ditandai di daftar, dan
  // mengetik jam baru tidak perlu menghapus yang lama dulu.
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _choose(int? minute) => Navigator.pop(context, (minute: minute));

  void _useTyped() {
    if (!_formKey.currentState!.validate()) return;
    _choose(parseTypedTime(_typed.text));
  }

  Widget _option(String label, int? minute) {
    final selected = widget.selected == minute;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? AppColors.brandSubtle
              : AppColors.subtleFill,
          foregroundColor: selected
              ? AppColors.brandStrong
              : AppColors.textPrimary,
          side: BorderSide(
            color: selected ? AppColors.brand : AppColors.subtleFill,
          ),
          minimumSize: const Size.fromHeight(AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.controlAll,
          ),
        ),
        onPressed: () => _choose(minute),
        child: Text(label),
      ),
    );
  }

  /// Kisi jam selebar lembar; kolomnya berkurang saat teks HP diperbesar.
  Widget _grid(List<int> minutes) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = (5 / scale).floor().clamp(2, 5);
      final width =
          (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final minute in minutes)
            SizedBox(
              width: width,
              child: _option(formatMinuteOfDay(minute), minute),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Padding(
    // Naik bersama keyboard saat mengetik jam.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Form(
      key: _formKey,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jam berangkat',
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
            'Yang muncul tebengan sekitar 15 menit sebelum atau sesudahnya.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Ketik jam',
            hint: 'Contoh: 07.30',
            icon: Icons.schedule_rounded,
            controller: _typed,
            keyboardType: TextInputType.datetime,
            inputFormatters: const [DepartureTimeFormatter()],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _useTyped(),
            validator: (value) => parseTypedTime(value ?? '') == null
                ? 'Tulis jam 00.00 sampai 23.59, misalnya 07.30.'
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(label: 'Pakai jam ini', onPressed: _useTyped),
          const SizedBox(height: AppSpacing.lg),
          Text('Atau pilih', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.sm),
          _option('Semua jam', null),
          for (final (name, first, last) in departureTimeGroups) ...[
            const SizedBox(height: AppSpacing.md),
            Text(name, style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.sm),
            _grid(halfHours(first, last)),
          ],
        ],
      ),
    ),
  );
}
