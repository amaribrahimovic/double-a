import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../domain/delivery/entities/delivery_intent.dart';
import '../../../routes/app_routes.dart';
import '../../../services/delivery_session_service.dart';

/// Controller for the Intent screen (step 2). Seeds three chip groups and an
/// energy value from the AI [IntentSuggestion], lets the user tweak them (with
/// custom additions), then turns the choices into a [DeliveryIntent] via
/// [DeliverySessionService.analyze].
class IntentController extends GetxController {
  IntentController(this._session);

  final DeliverySessionService _session;

  /// Chip options in display order (AI-suggested first, then any customs).
  final RxList<String> soundOptions = <String>[].obs;
  final RxList<String> feelOptions = <String>[].obs;
  final RxList<String> audienceOptions = <String>[].obs;

  /// Selected labels per group. Never allowed to empty out (min one).
  final RxSet<String> selectedSound = <String>{}.obs;
  final RxSet<String> selectedFeel = <String>{}.obs;
  final RxSet<String> selectedAudience = <String>{}.obs;

  /// Overall energy 0→1.
  final RxDouble energy = 0.5.obs;

  /// True while `/analyze` is in flight.
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final suggestion = _session.suggestion;
    if (suggestion == null) {
      // Nothing to configure — bail back to the previous step after build.
      WidgetsBinding.instance.addPostFrameCallback((_) => Get.back());
      return;
    }
    _seedGroup(soundOptions, selectedSound, suggestion.intent.deliveryEmotion);
    _seedGroup(feelOptions, selectedFeel, suggestion.intent.evokedEmotion);
    _seedGroup(audienceOptions, selectedAudience, suggestion.intent.audience);
    energy.value = suggestion.intent.energy.clamp(0.0, 1.0);
  }

  void _seedGroup(
    RxList<String> options,
    RxSet<String> selected,
    List<String> source,
  ) {
    options.assignAll(source);
    if (source.isNotEmpty) selected.add(source.first);
  }

  /// Human-readable energy tier for the section label.
  String get energyLabel {
    final value = energy.value;
    if (value < 0.33) return 'LOW';
    if (value < 0.66) return 'MEDIUM';
    return 'HIGH';
  }

  /// Toggle a chip, refusing any toggle that would leave the group empty.
  void toggle(RxSet<String> selected, String value) {
    if (selected.contains(value)) {
      if (selected.length <= 1) return; // keep at least one.
      selected.remove(value);
    } else {
      selected.add(value);
    }
  }

  void toggleSound(String value) => toggle(selectedSound, value);
  void toggleFeel(String value) => toggle(selectedFeel, value);
  void toggleAudience(String value) => toggle(selectedAudience, value);

  void onEnergyChanged(double value) => energy.value = value;

  void addCustomSound() => _promptCustom(soundOptions, selectedSound, 'sound');
  void addCustomFeel() => _promptCustom(feelOptions, selectedFeel, 'feeling');
  void addCustomAudience() =>
      _promptCustom(audienceOptions, selectedAudience, 'audience');

  /// Add [value] to [options] (if new) and select it.
  void _addCustom(RxList<String> options, RxSet<String> selected, String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    if (!options.contains(value)) options.add(value);
    selected.add(value);
  }

  /// Small inline dialog to type a custom value for a group.
  void _promptCustom(
    RxList<String> options,
    RxSet<String> selected,
    String noun,
  ) {
    final fieldController = TextEditingController();
    void commit() {
      _addCustom(options, selected, fieldController.text);
      Get.back();
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StyleConstants.radiusLg),
        ),
        title: Text('Add a $noun', style: AppTextStyle.title),
        content: TextField(
          controller: fieldController,
          autofocus: true,
          cursorColor: AppColors.primary,
          style: AppTextStyle.body,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => commit(),
          decoration: InputDecoration(
            hintText: 'Type a custom $noun…',
            hintStyle: AppTextStyle.body.copyWith(color: AppColors.inkFaint),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(StyleConstants.radiusMd),
              borderSide: BorderSide(color: AppColors.inkHairline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(StyleConstants.radiusMd),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(
              'Cancel',
              style: AppTextStyle.chipSelected.copyWith(color: AppColors.inkMuted),
            ),
          ),
          TextButton(
            onPressed: commit,
            child: Text(
              'Add',
              style: AppTextStyle.chipSelected.copyWith(color: AppColors.primaryDark),
            ),
          ),
        ],
      ),
    );
  }

  /// Start → step 3. Build the intent, analyze, then route to Recording.
  Future<void> start() async {
    if (isLoading.value) return;
    isLoading.value = true;
    final intent = DeliveryIntent(
      deliveryEmotion: selectedSound.toList(),
      evokedEmotion: selectedFeel.toList(),
      audience: selectedAudience.toList(),
      energy: energy.value,
    );
    final result = await _session.analyze(intent: intent);
    isLoading.value = false;
    result.fold(
      (failure) => Get.snackbar(
        'Could not start',
        failure.message,
        backgroundColor: AppColors.primary,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      ),
      (_) => Get.toNamed(Routes.recording),
    );
  }
}
