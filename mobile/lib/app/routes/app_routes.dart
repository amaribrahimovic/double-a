/// Route name constants. Reference `Routes.script` instead of the raw '/script'
/// string so renames are compiler-checked.
abstract class Routes {
  Routes._();

  static const String home = '/home';

  /// Step 1 — paste/write the script.
  static const String script = '/script';

  /// Step 2 — confirm the delivery intent.
  static const String intent = '/intent';

  /// Step 3 — record the take against the karaoke pitch track.
  static const String recording = '/recording';

  /// Step 4 — the scored delivery-match results.
  static const String results = '/results';

  /// Step 4a — the per-segment "full breakdown" of the scored take.
  static const String breakdown = '/breakdown';
}
