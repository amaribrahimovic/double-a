/// Spacing, radius and motion constants — the Overtone design tokens.
///
/// Using named steps (instead of magic numbers) keeps vertical rhythm and
/// corner rounding uniform across screens. See DESIGN.md.
class StyleConstants {
  const StyleConstants._();

  // Spacing scale (logical pixels).
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  // Corner radii.
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusCard = 14;
  static const double radiusButton = 15;
  static const double radiusInput = 18;
  static const double radiusLg = 20;
  static const double radiusMeter = 24;
  static const double radiusPill = 999;

  // Standard screen horizontal padding.
  static const double screenPadding = 16;

  // Fixed component sizes.
  static const double ctaHeight = 52;
  static const double circleButton = 34;

  // Common durations.
  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animNormal = Duration(milliseconds: 300);
  static const Duration countdownBeat = Duration(milliseconds: 700);
}
