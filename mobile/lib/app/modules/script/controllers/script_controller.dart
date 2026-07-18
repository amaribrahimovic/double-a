import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/styles/colors.dart';
import '../../../domain/delivery/entities/gender.dart';
import '../../../routes/app_routes.dart';
import '../../../services/delivery_session_service.dart';

/// Controller for the Script screen (step 1). Holds the draft script text, the
/// "let AI fix grammar" toggle and the in-flight loading flag as `Rx` values,
/// and delegates the network call to [DeliverySessionService]. Keep it thin:
/// no parsing or business rules here.
class ScriptController extends GetxController {
  ScriptController(this._session);

  final DeliverySessionService _session;

  /// Backs the [AppTextArea]; the controller owns and disposes it.
  final TextEditingController textController = TextEditingController();

  /// Mirror of [textController]'s text so the footer/CTA rebuild reactively.
  final RxString text = ''.obs;

  /// Whether the backend should grammar-check / de-filler the script.
  final RxBool shouldModify = true.obs;

  /// The reader's gender, sent to `/analyze` (not `/intent`).
  final Rx<Gender> gender = Gender.male.obs;

  /// True while `/intent` is in flight.
  final RxBool isLoading = false.obs;

  /// Words in the current draft (non-empty whitespace-delimited tokens).
  int get _wordCount {
    final trimmed = text.value.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  /// Reactive footer for the text area, e.g. `33 WORDS · ~13s`.
  String get footer {
    final words = _wordCount;
    if (words == 0) return '0 WORDS';
    final seconds = (words / 150 * 60).round();
    return '$words WORDS · ~${seconds}s';
  }

  /// True once there's something to send.
  bool get canContinue => text.value.trim().isNotEmpty;

  void onTextChanged(String value) => text.value = value;

  void onToggleModify(bool value) => shouldModify.value = value;

  void onSelectGender(Gender value) => gender.value = value;

  /// Read the clipboard into the field.
  Future<void> pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = data?.text;
    if (pasted == null || pasted.isEmpty) return;
    textController.text = pasted;
    text.value = pasted;
  }

  /// Continue → step 2. Fetch the AI intent suggestion, then route to Intent.
  Future<void> submit() async {
    if (!canContinue || isLoading.value) return;
    isLoading.value = true;
    final result = await _session.loadIntent(
      script: text.value.trim(),
      shouldModify: shouldModify.value,
      gender: gender.value,
    );
    isLoading.value = false;
    result.fold(
      (failure) => Get.snackbar(
        'Could not continue',
        failure.message,
        backgroundColor: AppColors.primary,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      ),
      (_) => Get.toNamed(Routes.intent),
    );
  }

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }
}
