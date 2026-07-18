/// API endpoint paths, relative to the flavor base URL (`.../api/v1`).
///
/// Mirrors the backend contract (see repo `docs/05-backend-api-design.md`).
/// Keep these here rather than scattering string literals across repositories.
class Endpoints {
  const Endpoints._();

  /// POST — grammar-check a script (optional) and suggest a delivery intent.
  static const String intent = '/intent';

  /// POST — mint an attempt and build the delivery plan from a transcript.
  static const String analyze = '/analyze';

  /// POST (multipart) — analyze a recording against the plan (DSP + coaching).
  static const String analyzeDelivery = '/analyze-delivery';

  /// POST — score a recorded attempt against its stored plan.
  /// Interpolate the attempt id: `scoreAttempt(id)`.
  static String scoreAttempt(String attemptId) => '/attempts/$attemptId/score';
}
