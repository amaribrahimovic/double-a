/// Asset paths for images and icons bundled under `assets/`.
///
/// Centralising paths here means a moved/renamed asset is a one-line change,
/// not a codebase-wide find-and-replace. Add entries as assets are added.
class AppIcons {
  const AppIcons._();

  static const String iconsPath = 'assets/icons';
  static const String imagesPath = 'assets/images';

  // Example — once you drop assets/icons/microphone.svg into the project:
  // static const String microphone = '$iconsPath/microphone.svg';
}
