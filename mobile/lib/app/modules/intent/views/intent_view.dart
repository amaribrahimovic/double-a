import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../widgets/core/buttons/app_cta_button.dart';
import '../../../widgets/core/chips/app_chip_wrap.dart';
import '../../../widgets/core/inputs/app_slider.dart';
import '../../../widgets/core/labels/section_label.dart';
import '../../../widgets/core/page/app_scaffold.dart';
import '../../../widgets/core/page/app_top_bar.dart';
import '../controllers/intent_controller.dart';

/// Step 2 — confirm how the take should land: three chip groups + energy.
class IntentView extends GetView<IntentController> {
  const IntentView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      topBar: AppTopBar(
        title: 'Intent',
        progressLabel: '2 / 4',
        onBack: Get.back,
        onClose: Get.back,
      ),
      bottomBar: Obx(
        () => AppCtaButton(
          label: 'Start recording',
          trailingIcon: Icons.fiber_manual_record,
          isLoading: controller.isLoading.value,
          onPressed: controller.start,
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Text('How should it land?', style: AppTextStyle.display),
          const SizedBox(height: StyleConstants.spaceMd),
          const _AiSuggestedRow(),
          const SizedBox(height: StyleConstants.spaceLg),
          Obx(
            () => AppChipWrap(
              label: 'YOU SOUND',
              // Read the Rx collections inside the Obx closure (via toList/toSet)
              // so GetX registers them and rebuilds on change.
              options: controller.soundOptions.toList(),
              selected: controller.selectedSound.toSet(),
              onToggle: controller.toggleSound,
              onAddCustom: controller.addCustomSound,
            ),
          ),
          const SizedBox(height: StyleConstants.spaceLg),
          Obx(
            () => AppChipWrap(
              label: 'THEY FEEL',
              options: controller.feelOptions.toList(),
              selected: controller.selectedFeel.toSet(),
              onToggle: controller.toggleFeel,
              onAddCustom: controller.addCustomFeel,
            ),
          ),
          const SizedBox(height: StyleConstants.spaceLg),
          Obx(
            () => AppChipWrap(
              label: 'AUDIENCE',
              options: controller.audienceOptions.toList(),
              selected: controller.selectedAudience.toSet(),
              onToggle: controller.toggleAudience,
              onAddCustom: controller.addCustomAudience,
            ),
          ),
          const SizedBox(height: StyleConstants.spaceLg),
          Obx(
            () => SectionLabel('Energy', trailing: controller.energyLabel),
          ),
          const SizedBox(height: StyleConstants.spaceSm),
          Obx(
            () => AppSlider(
              value: controller.energy.value,
              onChanged: controller.onEnergyChanged,
              minLabel: 'LOW',
              maxLabel: 'HIGH',
            ),
          ),
          const SizedBox(height: StyleConstants.spaceMd),
        ],
      ),
    );
  }
}

/// The small coral "✦ AI SUGGESTED" pill + hint caption under the headline.
class _AiSuggestedRow extends StatelessWidget {
  const _AiSuggestedRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
          ),
          child: Text(
            '✦ AI SUGGESTED',
            style: AppTextStyle.meta.copyWith(
              color: AppColors.primaryDark,
              letterSpacing: 1.5,
            ),
          ),
        ),
        const SizedBox(width: StyleConstants.spaceSm),
        Flexible(
          child: Text(
            'from your script — tap to tweak',
            style: AppTextStyle.caption,
          ),
        ),
      ],
    );
  }
}
