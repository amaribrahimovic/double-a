import 'package:get/get.dart';

import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/intent/bindings/intent_binding.dart';
import '../modules/intent/views/intent_view.dart';
import '../modules/recording/bindings/recording_binding.dart';
import '../modules/recording/views/recording_view.dart';
import '../modules/breakdown/bindings/breakdown_binding.dart';
import '../modules/breakdown/views/breakdown_view.dart';
import '../modules/results/bindings/results_binding.dart';
import '../modules/results/views/results_view.dart';
import '../modules/script/bindings/script_binding.dart';
import '../modules/script/views/script_view.dart';
import 'app_routes.dart';

/// GetPage definitions. Each page pairs a route with its view and binding
/// (lazy DI). Register a new module by adding a [GetPage] here.
class AppPages {
  const AppPages._();

  static final List<GetPage> pages = [
    GetPage(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.script,
      page: () => const ScriptView(),
      binding: ScriptBinding(),
    ),
    GetPage(
      name: Routes.intent,
      page: () => const IntentView(),
      binding: IntentBinding(),
    ),
    GetPage(
      name: Routes.recording,
      page: () => const RecordingView(),
      binding: RecordingBinding(),
    ),
    GetPage(
      name: Routes.results,
      page: () => const ResultsView(),
      binding: ResultsBinding(),
    ),
    GetPage(
      name: Routes.breakdown,
      page: () => const BreakdownView(),
      binding: BreakdownBinding(),
    ),
  ];
}
