import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFFF5F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const brand = Color(0xFFE9461D);
  static const brandAction = Color(0xFFC73A13);

  static const brandStrong = Color(0xFFC2380F);
  static const brandSubtle = Color(0xFFFDE7DF);
  static const accent = Color(0xFF22A06B);
  static const accentWarm = Color(0xFFFFC542);
  static const onAccentWarm = Color(0xFF5C3F00);
  static const successSubtle = Color(0xFFDCF3E8);
  static const successText = Color(0xFF0F7A52);
  static const textPrimary = Color(0xFF1B2440);
  static const textSecondary = Color(0xFF606880);
  static const onBrand = Color(0xFFFFFFFF);

  static const clockHint = Color(0xFF9FA6BC);
  static const border = Color(0xFFE6E8F0);
  static const subtleFill = Color(0xFFF1F2F7);
  static const headerGradient = LinearGradient(
    colors: [brandStrong, brandAction, brand],
    stops: [0, 0.65, 1],
  );
  static const cardShadow = Color(0x141B2440);
  static const locationFill = surface;
  static const routeOrigin = brand;
  static const routeDestination = successText;
  static const routeConnector = textSecondary;
}
