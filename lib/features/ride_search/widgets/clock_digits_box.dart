import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/ride_search/utils/departure_time_input.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Isi satu kotak jam digital.
///
/// Kotak yang diketuk langsung siap diganti: angka lamanya tinggal bayangan,
/// dan kembali lagi bila tidak jadi diketik.
class ClockDigitsController extends ChangeNotifier {
  ClockDigitsController({required this.max, int? initial})
    : _previous = initial == null ? '' : '$initial'.padLeft(2, '0') {
    text.text = _previous;
    text.addListener(notifyListeners);
    focus.addListener(_focusChanged);
  }

  final int max;
  final text = TextEditingController();
  final focus = FocusNode();
  String _previous;

  /// Angka yang dipakai: yang baru diketik, atau yang lama.
  String get value => text.text.isEmpty ? _previous : text.text;

  void _focusChanged() {
    if (focus.hasFocus) {
      _previous = value;
      text.clear();
    } else if (value.isNotEmpty) {
      text.text = value.padLeft(2, '0');
    }
    notifyListeners();
  }

  @override
  void dispose() {
    text.dispose();
    focus.dispose();
    super.dispose();
  }
}

/// Satu kotak jam digital (jam atau menit) yang diketik lewat papan angka.
class ClockDigitsBox extends StatelessWidget {
  const ClockDigitsBox({
    super.key,
    required this.label,
    required this.controller,
    this.autofocus = false,
    this.textInputAction = TextInputAction.done,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final ClockDigitsController controller;
  final bool autofocus;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: AppRadius.mdAll,
    borderSide: BorderSide(color: color, width: 3),
  );

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => TextField(
            controller: controller.text,
            focusNode: controller.focus,
            autofocus: autofocus,
            keyboardType: TextInputType.number,
            inputFormatters: [ClockDigitsFormatter(controller.max)],
            textInputAction: textInputAction,
            onChanged: onChanged,
            // Fokus diatur pemanggil, jadi tidak otomatis menutup keyboard.
            onEditingComplete: onSubmitted,
            textAlign: TextAlign.center,
            showCursor: false,
            enableInteractiveSelection: false,
            style: AppTextStyles.clock,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.textPrimary,
              contentPadding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
              ),
              hintText: controller.value.isEmpty ? '--' : controller.value,
              hintStyle: AppTextStyles.clock.copyWith(
                color: AppColors.clockHint,
              ),
              enabledBorder: _border(AppColors.textPrimary),
              focusedBorder: _border(AppColors.brand),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: AppTextStyles.caption),
      ],
    ),
  );
}
