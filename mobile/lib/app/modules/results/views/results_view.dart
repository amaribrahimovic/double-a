import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../domain/delivery/entities/delivery_result.dart';
import '../../../widgets/core/buttons/app_cta_button.dart';
import '../../../widgets/core/buttons/app_text_button.dart';
import '../../../widgets/core/page/app_scaffold.dart';
import '../../../widgets/core/page/app_top_bar.dart';
import '../controllers/results_controller.dart';
import 'widgets/action_row.dart';
import 'widgets/coaching_callout.dart';
import 'widgets/score_ring.dart';
import 'widgets/stat_tile.dart';

/// Step 4 — the scored delivery-match results (headline + score, supporting
/// pitch/pace stats, coaching), rendered from `/analyze-delivery`.
class ResultsView extends GetView<ResultsController> {
  const ResultsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      scrollable: false,
      topBar: AppTopBar(
        title: 'Results',
        onBack: () => Get.back<void>(),
        onClose: () => Get.until((route) => route.isFirst),
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const _Loading();
        final error = controller.error.value;
        if (error != null)
          return _Error(message: error, onRetry: controller.analyze);
        final result = controller.result.value;
        if (result == null) return const SizedBox.shrink();
        return _Results(result: result, segmentCount: controller.segmentCount);
      }),
      bottomBar: Obx(() {
        if (controller.isLoading.value || controller.result.value == null) {
          return const SizedBox.shrink();
        }
        return _BottomActions(
          isSaving: controller.isSaving.value,
          saved: controller.savedPath.value != null,
          onSave: controller.saveRecording,
          onRetry: controller.retryTake,
        );
      }),
    );
  }
}

// Loading / error --------------------------------------------------------------

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: StyleConstants.spaceMd),
          Text('SCORING YOUR TAKE', style: AppTextStyle.label),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(StyleConstants.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 40,
            ),
            const SizedBox(height: StyleConstants.spaceMd),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyle.body,
            ),
            const SizedBox(height: StyleConstants.spaceLg),
            AppCtaButton(label: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

// Data -------------------------------------------------------------------------

class _Results extends StatelessWidget {
  const _Results({required this.result, required this.segmentCount});

  final DeliveryResult result;
  final int segmentCount;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ResultsController>();
    final intentLine = _intentLine(result);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: StyleConstants.screenPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: StyleConstants.spaceMd),
          Text(
            'DELIVERY MATCH',
            style: AppTextStyle.label.copyWith(
              color: AppColors.primaryDark,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 3),
          Text('DID YOU SOUND HOW YOU WANTED TO?', style: AppTextStyle.meta),
          const SizedBox(height: StyleConstants.spaceMd),

          // Headline verdict.
          Text(result.verdict, style: AppTextStyle.heading),
          const SizedBox(height: StyleConstants.spaceMd),

          // Score ring + label.
          Row(
            children: [
              ScoreRing(score: result.score),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.matchLabel,
                      style: AppTextStyle.title.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 3),
                    Text(intentLine, style: AppTextStyle.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: StyleConstants.spaceLg),

          // Supporting stats.
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Pitch match',
                  subtitle: 'supporting',
                  value: result.pitchScore,
                ),
              ),
              const SizedBox(width: StyleConstants.spaceSm),
              Expanded(
                child: StatTile(
                  label: 'Pace',
                  subtitle: _paceSubtitle(result),
                  value: result.paceScore,
                ),
              ),
            ],
          ),
          const SizedBox(height: StyleConstants.spaceMd),

          // Coaching.
          CoachingCallout(
            primary: result.coachingPrimary,
            audienceNote: result.coachingAudienceNote,
          ),
          const SizedBox(height: StyleConstants.spaceMd),

          // Per-segment breakdown (Step 4a).
          ActionRow(
            icon: Icons.segment_rounded,
            title: 'See full breakdown',
            meta: '',
            onTap: controller.openBreakdown,
          ),
          // const SizedBox(height: StyleConstants.spaceSm),
          // ActionRow(
          //   icon: Icons.show_chart_rounded,
          //   title: 'Replay pitch trace',
          //   meta: 'you vs target',
          //   onTap: () => controller.comingSoon('Pitch-trace replay'),
          // ),
          const SizedBox(height: StyleConstants.spaceMd),
        ],
      ),
    );
  }

  String _paceSubtitle(DeliveryResult r) {
    if (r.paceVerdict.isNotEmpty) return r.paceVerdict;
    if (r.paceTargetWpm > 0) return '${r.paceActualWpm}/${r.paceTargetWpm} wpm';
    return 'supporting';
  }

  String _intentLine(DeliveryResult r) {
    final emotions = r.comparedEmotions.isEmpty
        ? 'your'
        : r.comparedEmotions.join(', ');
    return 'Close to your $emotions, ${r.comparedEnergy}-energy intent.';
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.isSaving,
    required this.saved,
    required this.onSave,
    required this.onRetry,
  });

  final bool isSaving;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppCtaButton(
          label: saved ? 'Saved to your device' : 'Save recording',
          trailingIcon: saved ? Icons.check_rounded : Icons.download_rounded,
          isLoading: isSaving,
          onPressed: onSave,
        ),
        const SizedBox(height: StyleConstants.spaceSm),
        AppTextButton(
          label: 'Retry this take',
          icon: Icons.refresh_rounded,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
