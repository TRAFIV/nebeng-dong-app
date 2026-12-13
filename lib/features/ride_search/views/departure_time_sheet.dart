import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/ride_search/utils/departure_time_input.dart';
import 'package:praktikum_mobile/features/ride_search/utils/ride_search_matcher.dart';
import 'package:praktikum_mobile/features/ride_search/widgets/clock_digits_box.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Hasil lembar jam; [minute] `null` berarti "Semua jam".
typedef DepartureTimeChoice = ({int? minute});

/// Membuka jam digital untuk mengetik jam berangkat.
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
  late final _hour = ClockDigitsController(
    max: 23,
    initial: widget.selected == null ? null : widget.selected! ~/ 60,
  );
  late final _minute = ClockDigitsController(
    max: 59,
    initial: widget.selected == null ? null : widget.selected! % 60,
  );

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _choose(int? minute) => Navigator.pop(context, (minute: minute));

  int? get _typed => clockMinuteOfDay(_hour.value, _minute.value);

  void _useTyped() {
    final minute = _typed;
    if (minute != null) return _choose(minute);
    _hour.focus.requestFocus();
  }

  /// Jam yang sudah lengkap langsung pindah ke kotak menit.
  void _hourChanged(String text) {
    if (text.length == 2 && clockError(text, '') == null) {
      _minute.focus.requestFocus();
    }
  }

  Widget _clock() => MediaQuery.withClampedTextScaling(
    // Angkanya sudah besar; dua kotak harus tetap muat berdampingan.
    maxScaleFactor: 1.5,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClockDigitsBox(
                label: 'Jam',
                controller: _hour,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onChanged: _hourChanged,
                onSubmitted: _minute.focus.requestFocus,
              ),
            ),
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Text(
                  ':',
                  style: AppTextStyles.clock.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ClockDigitsBox(
                label: 'Menit',
                controller: _minute,
                onSubmitted: _useTyped,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    // Naik bersama keyboard saat mengetik jam.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
              child: Text('Jam berangkat', style: AppTextStyles.headingMedium),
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
        const SizedBox(height: AppSpacing.lg),
        _clock(),
        const SizedBox(height: AppSpacing.md),
        ListenableBuilder(
          listenable: Listenable.merge([_hour, _minute]),
          builder: (context, _) {
            final minute = _typed;
            final error = clockError(_hour.value, _minute.value);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppButton(
                  label: minute == null
                      ? 'Pakai jam ini'
                      : 'Pakai jam ${formatMinuteOfDay(minute)}',
                  onPressed: minute == null ? null : _useTyped,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Semua jam',
          variant: AppButtonVariant.secondary,
          onPressed: () => _choose(null),
        ),
      ],
    ),
  );
}
