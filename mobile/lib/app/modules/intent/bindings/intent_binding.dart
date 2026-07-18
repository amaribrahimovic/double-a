import 'package:get/get.dart';

import '../../../services/delivery_session_service.dart';
import '../controllers/intent_controller.dart';

/// DI wiring for the Intent module. Constructs the controller on first use with
/// the shared [DeliverySessionService]; GetX disposes it when the route pops.
class IntentBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<IntentController>(
      () => IntentController(Get.find<DeliverySessionService>()),
    );
  }
}
