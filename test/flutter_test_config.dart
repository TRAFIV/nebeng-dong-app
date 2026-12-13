import 'dart:async';

import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/theme/app_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppMotion.ambientEnabled = false;
  AppClock.now = () => DateTime(2026, 11, 24, 7, 12);
  SharedPreferences.setMockInitialValues({});
  await testMain();
}
