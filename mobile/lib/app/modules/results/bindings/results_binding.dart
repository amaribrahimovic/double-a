import 'package:get/get.dart';

import '../../../services/delivery_session_service.dart';
import '../controllers/results_controller.dart';

/// DI for the Results module.
class ResultsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ResultsController>(
      () => ResultsController(Get.find<DeliverySessionService>()),
    );
  }
}
