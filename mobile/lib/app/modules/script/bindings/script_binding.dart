import 'package:get/get.dart';

import '../../../services/delivery_session_service.dart';
import '../controllers/script_controller.dart';

/// DI wiring for the Script module. Constructs the controller on first use with
/// the shared [DeliverySessionService]; GetX disposes it when the route pops.
class ScriptBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ScriptController>(
      () => ScriptController(Get.find<DeliverySessionService>()),
    );
  }
}
