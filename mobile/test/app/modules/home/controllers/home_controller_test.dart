import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:karaoke_coach/app/modules/home/controllers/home_controller.dart';
import 'package:karaoke_coach/flavors.dart';

/// Mirrors lib/app/modules/home/controllers/home_controller.dart.
void main() {
  setUp(() {
    Get.testMode = true;
    F.appFlavor = Flavor.dev;
  });

  tearDown(Get.reset);

  test('exposes the active flavor name', () {
    final controller = HomeController();
    expect(controller.appName.value, F.appName);
    expect(controller.appName.value, contains('Dev'));
  });
}
