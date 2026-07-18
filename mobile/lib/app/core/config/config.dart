import '../../../flavors.dart';

/// App-wide configuration and feature flags.
///
/// Flavor-dependent values (base URL, app name) come from [F]; this is the
/// place for values that are constant across flavors or are simple toggles.
class Config {
  const Config._();

  /// Base URL of the backend API for the active flavor.
  static String get apiBaseUrl => F.baseUrl;

  /// Network timeouts.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(minutes: 1);

  /// Default locale used before the user picks one.
  static const String defaultLanguageCode = 'en';

  // Feature flags -----------------------------------------------------------
  static const bool enablePitchVisualizer = true;

  // Testing / mock data -----------------------------------------------------
  /// When true, `POST /analyze` (the expensive AI call) is skipped and the app
  /// returns a bundled sample delivery plan from [mockAnalyzeAsset] instead.
  /// Flip to false to hit the real backend. See DeliveryRepository.analyze.
  static const bool useMockAnalyze = false;

  /// Bundled sample response used when [useMockAnalyze] is true.
  static const String mockAnalyzeAsset = 'assets/mocks/analyze_response.json';

  /// When true, `POST /analyze-delivery` (audio upload + AI coaching) is skipped
  /// and the app returns a bundled sample result from [mockAnalyzeDeliveryAsset]
  /// instead. Flip to false to hit the real backend (needs the WAV recording).
  /// See DeliveryRepository.analyzeDelivery.
  static const bool useMockAnalyzeDelivery = false;

  /// Bundled sample response used when [useMockAnalyzeDelivery] is true.
  static const String mockAnalyzeDeliveryAsset =
      'assets/mocks/analyze_delivery_response.json';

  /// Simulated latency for mock responses (so loaders still show).
  static const Duration mockLatency = Duration(milliseconds: 400);
}
