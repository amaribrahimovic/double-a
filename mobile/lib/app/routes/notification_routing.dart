import 'package:get/get.dart';

import 'app_routes.dart';

/// Maps deep links / push-notification payloads to in-app routes.
///
/// Stubbed for the starter — wire this to your notification service's
/// tap/open callback and translate the payload into a `Get.toNamed(...)`.
class NotificationRouting {
  const NotificationRouting._();

  /// Resolve a notification payload to a route and navigate.
  static void handle(Map<String, dynamic> payload) {
    final target = payload['route'] as String?;
    switch (target) {
      // case 'attempt':
      //   Get.toNamed(Routes.score, arguments: payload['attemptId']);
      //   break;
      default:
        Get.toNamed(Routes.home);
    }
  }
}
