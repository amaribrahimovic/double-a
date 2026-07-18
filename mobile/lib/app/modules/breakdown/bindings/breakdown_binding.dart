import 'package:get/get.dart';

import '../../../services/delivery_session_service.dart';
import '../controllers/breakdown_controller.dart';

/// DI for the Breakdown module.
class BreakdownBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BreakdownController>(
      () => BreakdownController(Get.find<DeliverySessionService>()),
    );
  }
}
