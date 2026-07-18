/// Translation keys (i18n).
///
/// These are *keys*, not user-facing copy — the actual strings live in
/// `assets/lang/<locale>.json`. Keys are `snake_case`; look them up with
/// GetX's `.tr` extension once the translation service is wired.
class AppStrings {
  const AppStrings._();

  static const String appTitle = 'app_title';
  static const String homeWelcome = 'home_welcome';
  static const String homeGetStarted = 'home_get_started';
}
