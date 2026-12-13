import 'package:flutter/material.dart';

import 'package:praktikum_mobile/theme/app_colors.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double ms = 12;
  static const double md = 16;
  static const double lg = 24;
}

abstract final class AppRadius {
  static const double md = 16;
  static const double control = 12;
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius controlAll = BorderRadius.all(
    Radius.circular(control),
  );
  static const BorderRadius pill = BorderRadius.all(Radius.circular(40));
}

abstract final class AppSizes {
  static const double touchTarget = 48;
  static const double locationHeight = 64;
  static const double routeRail = 24;
}

abstract final class AppDecorations {
  static const card = BoxDecoration(
    color: AppColors.surface,
    borderRadius: AppRadius.mdAll,
    border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
  );

  static const floating = BoxDecoration(
    color: AppColors.surface,
    borderRadius: AppRadius.mdAll,
    boxShadow: [
      BoxShadow(
        color: Color(0x261B2440),
        blurRadius: 24,
        offset: Offset(0, 10),
        spreadRadius: -12,
      ),
    ],
  );

  static const outlined = BoxDecoration(
    color: AppColors.surface,
    borderRadius: AppRadius.mdAll,
    border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
  );
}
