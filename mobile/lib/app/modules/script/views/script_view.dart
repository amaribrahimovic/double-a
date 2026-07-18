import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/style_constants.dart';
import '../../../domain/delivery/entities/gender.dart';
import '../../../widgets/core/buttons/app_cta_button.dart';
import '../../../widgets/core/buttons/app_text_button.dart';
import '../../../widgets/core/chips/app_choice_chip.dart';
import '../../../widgets/core/inputs/app_check_row.dart';
import '../../../widgets/core/inputs/app_text_area.dart';
import '../../../widgets/core/labels/section_label.dart';
import '../../../widgets/core/page/app_scaffold.dart';
import '../../../widgets/core/page/app_top_bar.dart';
import '../controllers/script_controller.dart';

/// Step 1 — paste or write the script, choose whether AI tidies it, continue.
class ScriptView extends GetView<ScriptController> {
  const ScriptView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      scrollable: false,
      topBar: AppTopBar(
        title: 'New script',
        progressLabel: '1 / 4',
        showBack: false,
        // onBack: Get.back,
        // onClose: Get.back,
      ),
      bottomBar: Obx(
            () =>
            AppCtaButton(
              label: 'Continue',
              trailingIcon: Icons.arrow_forward,
              enabled: controller.canContinue,
              isLoading: controller.isLoading.value,
              onPressed: controller.submit,
            ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          const SectionLabel('Paste or type your script'),
          const SizedBox(height: StyleConstants.spaceSm),
          Row(
            children: [
              Expanded(
                child: Text('What are you recording?',
                    style: AppTextStyle.display),
              ),
              AppTextButton(
                label: 'Paste',
                icon: Icons.content_paste,
                onPressed: controller.pasteFromClipboard,
              ),
            ],
          ),
          const SizedBox(height: StyleConstants.spaceMd),
          Expanded(
            child: Obx(
              () => AppTextArea(
                controller: controller.textController,
                hintText: 'Paste your script, or type a few lines…',
                footer: controller.footer,
                onChanged: controller.onTextChanged,
              ),
            ),
          ),
          const SizedBox(height: StyleConstants.spaceMd),
          Obx(
                () =>
                AppCheckRow(
                  value: controller.shouldModify.value,
                  onChanged: controller.onToggleModify,
                  title: 'Let AI fix grammar & filler',
                  subtitle: 'Tightens typos and "um"s — keeps your voice',
                ),
          ),
          const SizedBox(height: StyleConstants.spaceMd),
          const SectionLabel("Reader's voice"),
          const SizedBox(height: 10),
          Obx(
                () =>
                Wrap(
                  spacing: StyleConstants.spaceSm,
                  runSpacing: StyleConstants.spaceSm,
                  children: [
                    for (final option in Gender.values)
                      AppChoiceChip(
                        label: option.label,
                        selected: controller.gender.value == option,
                        onTap: () => controller.onSelectGender(option),
                      ),
                  ],
                ),
          ),
          const SizedBox(height: StyleConstants.spaceMd),
        ],
      ),
    );
  }
}
