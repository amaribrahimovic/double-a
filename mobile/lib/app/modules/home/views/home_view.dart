import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/style_constants.dart';
import '../controllers/home_controller.dart';

/// Home screen. `GetView` gives typed access to the bound controller via
/// `controller`, so the view stays stateless.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(StyleConstants.spaceLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mic_none_rounded, size: 64),
              const SizedBox(height: StyleConstants.spaceMd),
              Obx(
                () => Text(
                  controller.appName.value,
                  style: AppTextStyle.title,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: StyleConstants.spaceSm),
              Text(
                'Starter scaffold — ready for feature modules.',
                style: AppTextStyle.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
