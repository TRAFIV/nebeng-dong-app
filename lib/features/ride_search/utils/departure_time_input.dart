import 'package:flutter/services.dart';

class ClockDigitsFormatter extends TextInputFormatter {
  const ClockDigitsFormatter(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final deleting = raw.length < oldValue.text.length;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final restart = oldValue.text.length == 2 && raw.length == 3;
    var text = restart && digits.length == 3
        ? digits.substring(2)
        : digits.length > 2
        ? digits.substring(0, 2)
        : digits;
    if (!deleting && text.length == 1) {
      final finished = digits.length < raw.length || int.parse(text) * 10 > max;
      if (finished) text = '0$text';
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int? clockMinuteOfDay(String hourText, String minuteText) {
  final hour = int.tryParse(hourText);
  final minute = minuteText.isEmpty ? 0 : int.tryParse(minuteText);
  if (hour == null || minute == null || hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

String? clockError(String hourText, String minuteText) {
  if ((int.tryParse(hourText) ?? 0) > 23) {
    return 'Jamnya dari 00 sampai 23, ya.';
  }
  if ((int.tryParse(minuteText) ?? 0) > 59) {
    return 'Menitnya dari 00 sampai 59, ya.';
  }
  return null;
}
