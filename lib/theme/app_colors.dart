import 'package:flutter/material.dart';

/// Palette for the reader.
///
/// The colours come from `assets/logo.png` — a layered wave settling from blue
/// into green. Water is the book's own central image (上善若水, ch. 8), so the
/// wave is treated as the app's one piece of colour and given a job: it marks
/// **position**. See [tide].
///
/// Everything else is ink on damp paper. The neutrals are deliberately cool —
/// a blue-black rather than a warm brown-black, matching pine-soot ink (松烟墨)
/// and the logo's world of water rather than parchment.
abstract final class AppColors {
  // --- The wave -------------------------------------------------------------
  //
  // Only the two ends of the logo's ramp are used as colour. The pale middle
  // bands are too light to read as a mark on paper, so they are left to the
  // logo itself.

  /// Head of the wave — chapter 1.
  static const Color tideHead = Color(0xFF6194AC);

  /// Foot of the wave — chapter 81.
  static const Color tideFoot = Color(0xFF5C998B);

  /// Head of the wave, lifted for dark surfaces.
  static const Color tideHeadDark = Color(0xFF7FADC3);

  /// Foot of the wave, lifted for dark surfaces.
  static const Color tideFootDark = Color(0xFF94C5A7);

  /// The wave colour at [t], where 0 is the first chapter and 1 is the last.
  ///
  /// The two ends sit at almost the same lightness, so every step of the ramp
  /// stays legible against both papers — the hue moves, the contrast does not.
  static Color tide(double t, Brightness brightness) {
    final double clamped = t.clamp(0, 1);
    return Color.lerp(
      brightness == Brightness.light ? tideHead : tideHeadDark,
      brightness == Brightness.light ? tideFoot : tideFootDark,
      clamped,
    )!;
  }

  // --- Light: ink on damp paper --------------------------------------------

  /// Page. A cool, slightly green off-white — paper that has met water.
  static const Color paper = Color(0xFFEDF2F1);

  /// Raised surfaces: the player bar, sheets.
  static const Color paperRaised = Color(0xFFF6F9F8);

  /// The source text. Blue-black, the colour pine-soot ink actually dries to.
  static const Color ink = Color(0xFF10202A);

  /// The translation, and any text that answers to the source rather than
  /// leading it.
  static const Color inkSoft = Color(0xFF46595F);

  /// Labels, counts, and text the eye should skip unless it is looking for it.
  static const Color inkFaint = Color(0xFF7C8D92);

  /// Hairlines.
  static const Color rule = Color(0xFFD3DEDC);

  // --- Dark ------------------------------------------------------------------

  static const Color paperDark = Color(0xFF0E1518);
  static const Color paperRaisedDark = Color(0xFF162024);
  static const Color inkDark = Color(0xFFE3EBEA);
  static const Color inkSoftDark = Color(0xFFA3B4B7);
  static const Color inkFaintDark = Color(0xFF6E8085);
  static const Color ruleDark = Color(0xFF243236);

  static const Color white = Color(0xFFFFFFFF);
}
