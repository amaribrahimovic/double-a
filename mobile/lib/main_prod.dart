import 'package:flutter/widgets.dart';
import 'package:get_storage/get_storage.dart';

import 'app.dart';
import 'flavors.dart';

/// Production entrypoint. Run with: flutter run -t lib/main_prod.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  F.appFlavor = Flavor.prod;
  await GetStorage.init();
  runApp(const App());
}
