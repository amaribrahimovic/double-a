import 'package:flutter/widgets.dart';
import 'package:get_storage/get_storage.dart';

import 'app.dart';
import 'flavors.dart';

/// Staging entrypoint. Run with: flutter run -t lib/main_stg.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  F.appFlavor = Flavor.stg;
  await GetStorage.init();
  runApp(const App());
}
