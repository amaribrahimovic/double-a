import 'package:flutter/widgets.dart';
import 'package:get_storage/get_storage.dart';

import 'app.dart';
import 'flavors.dart';

/// Default (dev) entrypoint.
///
/// Run staging/prod with their dedicated entrypoints, e.g.
///   flutter run -t lib/main_stg.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  F.appFlavor = Flavor.dev;
  await GetStorage.init();
  runApp(const App());
}
