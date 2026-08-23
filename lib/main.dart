import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';

void main() {
  runApp(const TaoTeChingApp());
}

class TaoTeChingApp extends StatelessWidget {
  const TaoTeChingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tao Te Ching',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(
        brightness: Brightness.light,
        paper: AppColors.paper,
        raised: AppColors.paperRaised,
        ink: AppColors.ink,
        soft: AppColors.inkSoft,
        faint: AppColors.inkFaint,
        rule: AppColors.rule,
      ),
      darkTheme: _buildTheme(
        brightness: Brightness.dark,
        paper: AppColors.paperDark,
        raised: AppColors.paperRaisedDark,
        ink: AppColors.inkDark,
        soft: AppColors.inkSoftDark,
        faint: AppColors.inkFaintDark,
        rule: AppColors.ruleDark,
      ),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}

/// Builds one of the two themes.
///
/// The scheme is written out by hand rather than seeded from a single colour:
/// the palette is ink on paper plus one wave, and `fromSeed` would round all of
/// it into its own tonal ramp.
ThemeData _buildTheme({
  required Brightness brightness,
  required Color paper,
  required Color raised,
  required Color ink,
  required Color soft,
  required Color faint,
  required Color rule,
}) {
  // Controls take the head of the wave: the one place chrome is allowed colour.
  final Color accent = AppColors.tide(0, brightness);

  final ColorScheme colorScheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: brightness == Brightness.light
        ? AppColors.white
        : AppColors.paperDark,
    secondary: AppColors.tide(1, brightness),
    onSecondary: brightness == Brightness.light
        ? AppColors.white
        : AppColors.paperDark,
    error: const Color(0xFFB3261E),
    onError: AppColors.white,
    surface: paper,
    onSurface: ink,
    // The translation, and any text answering to the source.
    onSurfaceVariant: soft,
    // Raised chrome: the player bar.
    surfaceContainer: raised,
    // Hairlines.
    outlineVariant: rule,
    outline: faint,
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: paper,
    textTheme: AppTextStyles.textTheme(ink: ink, soft: soft, faint: faint),
    appBarTheme: AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: DividerThemeData(color: rule, space: 1, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: AppTextStyles.caption.copyWith(color: paper),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
    ),
    splashFactory: InkSparkle.splashFactory,
  );
}
