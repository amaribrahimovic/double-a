import 'package:get/get.dart';

import '../../../services/delivery_session_service.dart';
import '../../../services/pitch_service.dart';
import '../controllers/recording_controller.dart';

/// DI for the recording module. The [PitchService] is scoped to the take
/// (created and disposed with the controller); the session service is the
/// permanent app singleton.
class RecordingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PitchService>(() => PitchService());
    Get.lazyPut<RecordingController>(
      () => RecordingController(
        Get.find<DeliverySessionService>(),
        Get.find<PitchService>(),
      ),
    );
  }
}
