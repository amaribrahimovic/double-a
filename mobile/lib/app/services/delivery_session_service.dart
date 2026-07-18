import 'package:get/get.dart';

import '../data/delivery_repository/delivery_repository.dart';
import '../data/delivery_repository/models/delivery_requests.dart';
import '../domain/delivery/entities/delivery_intent.dart';
import '../domain/delivery/entities/delivery_plan.dart';
import '../domain/delivery/entities/delivery_result.dart';
import '../domain/delivery/entities/gender.dart';
import '../utils/failures/failure.dart';
import '../utils/result/either.dart';

/// Session state for one delivery attempt as the user moves Script → Intent →
/// Recording. Holds the confirmed script, the chosen intent and the resulting
/// [DeliveryPlan] (including its `attemptId`) so screens don't re-pass data
/// through route arguments and scoring can reference the stored plan.
///
/// Orchestration + cross-screen state → lives in `services/` (see
/// PROJECT_STRUCTURE.md).
class DeliverySessionService extends GetxService {
  DeliverySessionService(this._repository);

  final DeliveryRepository _repository;

  /// The reader's gender, chosen on the Script screen (step 1). Not part of
  /// `/intent`; sent to `/analyze` so the plan targets an appropriate pitch.
  Gender gender = Gender.male;

  /// The AI intent suggestion (script + ranked options) from `/intent`.
  IntentSuggestion? suggestion;

  /// The delivery plan (segments, per-word pitch, attemptId) from `/analyze`.
  DeliveryPlan? plan;

  /// Path to the WAV recording the user just performed (set on completion of
  /// the recording take). Uploaded to `/analyze-delivery`.
  String? recordingPath;

  /// The scored result from `/analyze-delivery` (Step 4).
  DeliveryResult? result;

  String get script => suggestion?.script ?? '';

  /// Step 1 → 2. Grammar-check the script and fetch intent suggestions. The
  /// chosen [gender] is stashed here (not sent to `/intent`) for later use by
  /// [analyze].
  Future<Either<Failure, IntentSuggestion>> loadIntent({
    required String script,
    required bool shouldModify,
    required Gender gender,
  }) async {
    this.gender = gender;
    final result = await _repository.suggestIntent(
      IntentRequest(script: script, shouldModify: shouldModify),
    );
    result.fold((_) {}, (value) => suggestion = value);
    return result;
  }

  /// Step 2 → 3. Turn the confirmed script + chosen intent into a plan.
  Future<Either<Failure, DeliveryPlan>> analyze({
    required DeliveryIntent intent,
    int? targetWpm,
  }) async {
    final result = await _repository.analyze(
      AnalyzeRequest(
        script: script,
        intent: intent,
        gender: gender,
        targetWpm: targetWpm,
      ),
    );
    result.fold((_) {}, (value) => plan = value);
    return result;
  }

  /// Step 3 → 4. Score the recorded take against the plan. The repository
  /// requires the recording only on the real path; the mock path ignores it,
  /// so Results can be exercised on a device without a working mic.
  Future<Either<Failure, DeliveryResult>> analyzeDelivery() async {
    final currentPlan = plan;
    if (currentPlan == null) {
      return const Left(
        UnknownFailure('No delivery plan — analyze a script first.'),
      );
    }
    final res = await _repository.analyzeDelivery(
      audioPath: recordingPath,
      segments: currentPlan.segments,
      intent: currentPlan.intent,
    );
    res.fold((_) {}, (value) => result = value);
    return res;
  }

  /// Clear session state (e.g. starting a brand-new script).
  void reset() {
    gender = Gender.male;
    suggestion = null;
    plan = null;
    recordingPath = null;
    result = null;
  }
}
