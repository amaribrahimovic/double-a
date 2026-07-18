import 'package:get/get.dart';

import '../../../../flavors.dart';

/// Controller for the home screen. Holds UI state as `Rx` values and calls
/// usecases (none yet — this is the starter shell). Keep controllers thin:
/// no networking or business rules here, delegate to usecases/services.
class HomeController extends GetxController {
  /// Name of the running flavor, shown on the home screen so it's obvious
  /// which build is installed.
  final RxString appName = F.appName.obs;
}
