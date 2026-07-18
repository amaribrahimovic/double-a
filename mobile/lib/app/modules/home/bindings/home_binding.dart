import 'package:get/get.dart';

import '../controllers/home_controller.dart';

/// DI wiring for the home module. `lazyPut` constructs the controller on first
/// use and GetX disposes it when the route is popped.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(HomeController.new);
  }
}
