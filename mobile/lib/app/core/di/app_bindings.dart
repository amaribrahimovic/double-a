import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../data/delivery_repository/delivery_repository.dart';
import '../../services/delivery_session_service.dart';
import '../network/dio_client.dart';

/// App-wide dependency injection registered once at startup (before the first
/// route). Screen-specific controllers are bound per-module in their own
/// bindings; long-lived singletons (networking, session) live here.
class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.put<Dio>(DioClient.create(), permanent: true);
    Get.put<DeliveryRepository>(
      DeliveryRepository(Get.find<Dio>()),
      permanent: true,
    );
    Get.put<DeliverySessionService>(
      DeliverySessionService(Get.find<DeliveryRepository>()),
      permanent: true,
    );
  }
}
