import 'package:flutter/material.dart';

/// Typography for the reader, in three roles.
///
/// * [source] — **Noto Serif SC**, a Song face (宋体): the typeface Chinese
///   books are printed in. It carries the personality of the app, and it is
///   the only face the classical text is ever set in.
/// * [translation] — **Spectral**, a cool, open, low-contrast screen serif.
///   Deliberately quieter than the source, so a chapter reads as text first
///   and gloss second.
/// * [ui] — **Noto Sans**: labels, counts, controls. Utility faces should be
///   neutral and stay out of the way.
///
/// Noto Serif SC and Noto Sans ship as variable fonts, so their weight lives on
/// a `wght` axis rather than in separate files. Both default that axis to its
/// thinnest instance, which means a style setting only [TextStyle.fontWeight]
/// renders hairline-thin. The builders below always set the axis and the weight
/// together — prefer them over hand-rolling a [TextStyle]. Spectral ships as
/// static weights and needs no axis.
abstract final class AppTextStyles {
  static const String sourceFamily = 'Noto Serif SC';
  static const String translationFamily = 'Spectral';
  static const String uiFamily = 'Noto Sans';

  /// Mixed strings — a chapter numeral beside Latin, an English label beside
  /// Han — fall through to the other family rather than rendering as tofu.
  static const List<String> _sourceFallback = <String>[uiFamily];
  static const List<String> _latinFallback = <String>[sourceFamily];

  /// The classical Chinese text, and Chinese used as content rather than
  /// chrome (chapter titles, the two section names, the book's own title).
  static TextStyle source({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    double? letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: sourceFamily,
      fontFamilyFallback: _sourceFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: <FontVariation>[
        FontVariation('wght', fontWeight.value.toDouble()),
      ],
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// The English translation. Static weights, so no `wght` axis.
  static TextStyle translation({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    double? letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: translationFamily,
      fontFamilyFallback: _latinFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// Chrome: section labels, chapter counts, buttons, captions.
  static TextStyle ui({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    double? letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: uiFamily,
      fontFamilyFallback: _latinFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: <FontVariation>[
        FontVariation('wght', fontWeight.value.toDouble()),
      ],
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  // --- Reading ---------------------------------------------------------------
  //
  // Han characters carry far more ink per line than Latin, so the source is set
  // larger and much more openly. Chapter 11 is about the usefulness of what
  // isn't there; the leading here is the one place to take that literally.

  /// The classical text, at reading size.
  static TextStyle chapterSource(double scale) =>
      source(fontSize: 22 * scale, height: 2.05, letterSpacing: 1.4);

  /// The English translation, set against [chapterSource].
  static TextStyle chapterTranslation(double scale) =>
      translation(fontSize: 17.5 * scale, height: 1.78, letterSpacing: 0.05);

  // --- The table of contents ------------------------------------------------

  /// The book's title, set vertically in the masthead. Tight leading keeps the
  /// three stacked characters to about the height of the English title and
  /// its line beneath, so the two halves of the masthead balance.
  static final TextStyle mastheadChinese = source(
    fontSize: 23,
    fontWeight: FontWeight.w500,
    height: 1.08,
    letterSpacing: 2,
  );

  /// The English title beside it.
  static final TextStyle mastheadEnglish = translation(
    fontSize: 34,
    fontWeight: FontWeight.w500,
    height: 1.1,
    letterSpacing: -0.4,
  );

  /// A chapter's Chinese numeral in the contents — 一, 二, … 八十一.
  ///
  /// Shares [tocIncipit]'s size and leading so the two sit on one baseline;
  /// the numeral is held back by colour rather than by scale.
  static final TextStyle tocNumeral = source(
    fontSize: 17.5,
    height: 1.55,
    letterSpacing: 1,
  );

  /// A chapter's opening words, in Chinese.
  static final TextStyle tocIncipit = source(
    fontSize: 17.5,
    height: 1.55,
    letterSpacing: 1,
  );

  /// The same opening, in English.
  static final TextStyle tocGloss = translation(fontSize: 14, height: 1.5);

  /// The name of a section — 道经 / 德经.
  static final TextStyle sectionChinese = source(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 3,
  );

  // --- Chapter chrome --------------------------------------------------------

  /// The chapter heading, e.g. 第八十一章.
  static final TextStyle chapterTitle = source(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 2,
  );

  /// Small all-caps labels: section names, column headers.
  static final TextStyle label = ui(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 1.5,
  );

  /// Counts, ranges, and positions — figures that should not jitter as they
  /// change.
  static final TextStyle figure = ui(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.4,
  ).copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]);

  /// Secondary text: hints, empty and error states.
  static final TextStyle caption = ui(
    fontSize: 13,
    height: 1.45,
    letterSpacing: 0.1,
  );

  /// Text on buttons.
  static final TextStyle button = ui(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.3,
  );

  /// Material's [TextTheme], so widgets reading from the ambient theme pick up
  /// the right face by default. Body slots get the translation face — that is
  /// what "body text in English" means here.
  static TextTheme textTheme({
    required Color ink,
    required Color soft,
    required Color faint,
  }) {
    return TextTheme(
      displayLarge: mastheadEnglish.copyWith(fontSize: 42, color: ink),
      displayMedium: mastheadEnglish.copyWith(fontSize: 36, color: ink),
      displaySmall: mastheadEnglish.copyWith(color: ink),
      headlineLarge: translation(
        fontSize: 26,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: ink,
      ),
      headlineMedium: translation(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: ink,
      ),
      headlineSmall: translation(
        fontSize: 19,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: ink,
      ),
      titleLarge: translation(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: ink,
      ),
      titleMedium: translation(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: ink,
      ),
      titleSmall: ui(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: soft,
      ),
      bodyLarge: translation(fontSize: 17, height: 1.65, color: ink),
      bodyMedium: translation(fontSize: 15, height: 1.6, color: soft),
      bodySmall: caption.copyWith(color: faint),
      labelLarge: button.copyWith(color: ink),
      labelMedium: label.copyWith(color: soft),
      labelSmall: caption.copyWith(fontSize: 11, color: faint),
    );
  }
}
