import 'package:flutter/material.dart';

/// App colour palette — the Overtone design system (see DESIGN.md).
///
/// Reference these instead of hard-coding `Color(0x...)` at call sites so the
/// theme stays consistent and re-skinnable. Coral (`primary`) is the single
/// accent: it belongs to actions and to the user's live pitch.
class AppColors {
  const AppColors._();

  // Warm cream surfaces --------------------------------------------------------
  static const Color canvas = Color(0xFFE7E2D8); // outermost wash
  static const Color background = Color(0xFFF5F1E9); // app screen background
  static const Color surfaceAlt = Color(0xFFF1ECE1); // grouped panel
  static const Color surface = Color(0xFFFFFFFF); // white cards

  // Coral accent ---------------------------------------------------------------
  static const Color primary = Color(0xFFFF5C39);
  static const Color primaryLight = Color(0xFFFF7A5C); // "YOU" live pitch
  static const Color primaryDark = Color(0xFFC8461F); // coral text on light

  // Ink & darks ----------------------------------------------------------------
  static const Color ink = Color(0xFF1B1820);
  static const Color meterSurface = Color(0xFF211E26); // pitch-meter bg
  static const Color frame = Color(0xFF141216); // device frame / deepest

  // Semantic -------------------------------------------------------------------
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFFCC00);
  static const Color error = Color(0xFFFF3B30);

  // Muted ink helpers — opacity over [ink] so call sites stay clean.
  static Color get inkMuted => ink.withValues(alpha: 0.55);
  static Color get inkFaint => ink.withValues(alpha: 0.40);
  static Color get inkHairline => ink.withValues(alpha: 0.10);
  static Color get ghostFill => ink.withValues(alpha: 0.06);

  /// Coral shadow used under raised coral surfaces (CTA, selected chips).
  static Color get coralShadow => primary.withValues(alpha: 0.34);
}
