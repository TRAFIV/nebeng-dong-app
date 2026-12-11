import 'package:flutter/material.dart';
import 'package:praktikum_mobile/features/reputation/data/rating_repository.dart';
import 'package:praktikum_mobile/features/reputation/views/rating_history_screen.dart';
import 'package:praktikum_mobile/theme/app_theme.dart';

class RatingDemoApp extends StatelessWidget {
  const RatingDemoApp({super.key, required this.repository, this.theme});
  final RatingRepository repository;
  final ThemeData? theme;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nebeng Dong · Rating',
    debugShowCheckedModeBanner: false,
    theme: theme ?? AppTheme.light,
    home: RatingHistoryScreen(repository: repository),
  );
}
