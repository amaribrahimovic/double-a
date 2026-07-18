import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../domain/delivery/entities/delivery_result.dart';
import '../../../routes/app_routes.dart';
import '../../../services/delivery_session_service.dart';

/// Controller for the Results screen (step 4). On init it uploads the recorded
/// take to `/analyze-delivery` and exposes the scored [DeliveryResult]. Also
/// handles saving the recording to a persistent local file and retrying.
class ResultsController extends GetxController {
  ResultsController(this._session);

  final DeliverySessionService _session;

  final Rxn<DeliveryResult> result = Rxn<DeliveryResult>();
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  /// Persisted local path once the user saves the take (null until saved).
  final RxnString savedPath = RxnString();
  final RxBool isSaving = false.obs;

  /// Number of segments in the plan — shown on the breakdown row.
  int get segmentCount => _session.plan?.segments.length ?? 0;

  @override
  void onInit() {
    super.onInit();
    analyze();
  }

  /// Call `/analyze-delivery` (or the mock) and store the result.
  Future<void> analyze() async {
    isLoading.value = true;
    error.value = null;
    final res = await _session.analyzeDelivery();
    res.fold(
      (failure) => error.value = failure.message,
      (value) => result.value = value,
    );
    isLoading.value = false;
  }

  /// Primary CTA — copy the recorded WAV out of the temp dir into the app's
  /// documents folder so it persists as a local file the user keeps.
  Future<void> saveRecording() async {
    if (isSaving.value) return;
    final source = _session.recordingPath;
    if (source == null) {
      _snack('Nothing to save', 'The recording is unavailable.');
      return;
    }
    isSaving.value = true;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final takesDir = Directory('${docs.path}/takes');
      if (!await takesDir.exists()) {
        await takesDir.create(recursive: true);
      }
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final dest = '${takesDir.path}/take_$stamp.wav';
      await File(source).copy(dest);
      savedPath.value = dest;
      _snack('Recording saved', dest);
    } catch (_) {
      _snack('Save failed', 'Could not write the recording to storage.');
    } finally {
      isSaving.value = false;
    }
  }

  /// Retry — go back to the recording screen to perform the take again.
  void retryTake() => Get.back<void>();

  /// Open the per-segment full breakdown (Step 4a). The scored result is held
  /// on the session, so the breakdown screen reads it directly.
  void openBreakdown() => Get.toNamed<void>(Routes.breakdown);

  /// Placeholder for not-yet-built destinations (breakdown, replay, compare).
  void comingSoon(String what) => _snack('Coming soon', '$what is on the way.');

  void _snack(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.primary,
      colorText: Colors.white,
      margin: const EdgeInsets.all(StyleConstants.spaceMd),
      duration: const Duration(seconds: 3),
    );
  }
}
