import 'package:flutter/services.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

Future<void> loadAppFonts() async {
  final app = FontLoader(AppTextStyles.fontFamily);
  for (final weight in ['regular', 'medium', 'semibold', 'bold', 'extrabold']) {
    app.addFont(rootBundle.load('assets/fonts/plusjakartasans-$weight.ttf'));
  }
  await app.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}
