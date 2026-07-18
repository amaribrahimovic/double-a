/// Keys for local key-value storage (GetStorage / SharedPreferences).
///
/// Use constants so a typo in one place doesn't silently read/write a
/// different slot than another.
class StorageKeys {
  const StorageKeys._();

  static const String authToken = 'auth_token';
  static const String refreshToken = 'refresh_token';
  static const String languageCode = 'language_code';
  static const String onboardingComplete = 'onboarding_complete';
}
