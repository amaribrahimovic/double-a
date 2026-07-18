import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/core/buttons/app_cta_button.dart';
import '../../../widgets/core/buttons/app_text_button.dart';
import '../../../widgets/core/page/app_scaffold.dart';
import '../../../widgets/core/page/app_top_bar.dart';
import '../controllers/recording_controller.dart';
import '../controllers/recording_phase.dart';
import 'widgets/lyric_scroll.dart';
import 'widgets/pitch_line.dart';
import 'widgets/record_controls.dart';

/// Step 3 — the karaoke recording screen. The star of the app: a compact dark
/// pitch *line* meter sweeps the plan's intended contour while the singer's live
/// pitch is traced over it; the full script sits below as one styled block that
/// scrolls to keep the active word in view; controls run Start → countdown →
/// record → (Reset / Stop) → Continue-on-complete.
class RecordingView extends GetView<RecordingController> {
  const RecordingView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      scrollable: false,
      bodyPadding: const EdgeInsets.symmetric(horizontal: 12),
      topBar: Obx(
        () => AppTopBar(
          title: 'Recording',
          subtitle: 'Segment ${controller.activeSegmentIndex + 1}'
              ' / ${controller.plan.segments.length}',
          onBack: () => Get.back<void>(),
          stepCount: controller.plan.segments.length,
          stepIndex: controller.activeSegmentIndex,
          trailing: controller.isRecording
              ? const _RecPill()
              : const SizedBox(width: StyleConstants.circleButton),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: StyleConstants.spaceSm),
          // Compact line meter, sized like the design's pitch HUD (~132pt).
          SizedBox(height: 140, child: _meter()),
          const SizedBox(height: StyleConstants.spaceMd),
          // The full script expands to fill the remaining space and scrolls.
          Expanded(child: _lyric()),
          const SizedBox(height: StyleConstants.spaceSm),
          SizedBox(height: 168, child: _controls()),
        ],
      ),
    );
  }

  // Pitch meter ----------------------------------------------------------------
  Widget _meter() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.meterSurface,
        borderRadius: BorderRadius.circular(StyleConstants.radiusMeter),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.20),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Obx(
              () => PitchLine(
                targetContour: controller.targetContour,
                liveTrace: controller.livePitchTrace,
                progress: controller.progress,
                windowFrac: _windowFrac(),
                // Line stays visible always; softened (not hidden) while the
                // take hasn't started sweeping yet.
                dim: !(controller.isRecording || controller.isCompleted),
              ),
            ),
          ),
          // Legend.
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: DefaultTextStyle(
              style: AppTextStyle.label.copyWith(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('PITCH'),
                  Row(
                    children: [
                      Text('╌ FLOW   ',
                          style: AppTextStyle.label.copyWith(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 8,
                          )),
                      Text('━ YOU',
                          style: AppTextStyle.label.copyWith(
                            color: AppColors.primaryLight,
                            fontSize: 8,
                          )),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Countdown overlay.
          Obx(() {
            final label = controller.countdownLabel.value;
            if (label.isEmpty) return const SizedBox.shrink();
            return Center(
              child: Text(
                label,
                style: AppTextStyle.heading.copyWith(
                  color: AppColors.primaryLight,
                  fontSize: 96,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// How much of the take is visible across the meter at once — a scrolling
  /// window of roughly 6s so the pitch flow glides in rather than the whole
  /// script being squeezed edge-to-edge.
  double _windowFrac() {
    final total = controller.totalMs;
    if (total <= 0) return 1;
    return (6000 / total).clamp(0.16, 1.0);
  }

  // Lyric ----------------------------------------------------------------------
  Widget _lyric() {
    return Obx(() {
      // touch elapsedMs so the active word tracks the timeline.
      controller.elapsedMs.value;
      final counting = controller.isCountingDown;
      final segIndex = counting ? -1 : controller.activeSegmentIndex;
      final wordIndex = counting ? -1 : controller.activeWordIndexIn(segIndex);
      return LyricScroll(
        segments: controller.plan.segments,
        activeSegment: segIndex,
        activeWord: wordIndex,
      );
    });
  }

  // Controls -------------------------------------------------------------------
  Widget _controls() {
    return Obx(() {
      switch (controller.phase.value) {
        case RecordingPhase.idle:
          return _StartButton(onTap: controller.start);
        case RecordingPhase.countdown:
          return Center(
            child: Text('GET READY', style: AppTextStyle.label),
          );
        case RecordingPhase.recording:
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'STOP ENDS THE TAKE · READ IT ALL TO SCORE',
                style: AppTextStyle.label,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: StyleConstants.spaceMd),
              RecordControls(
                onReset: controller.reset,
                onStop: controller.stop,
                elapsedLabel: _fmt(controller.elapsedMs.value),
              ),
            ],
          );
        case RecordingPhase.completed:
          return _completed();
      }
    });
  }

  Widget _completed() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('TAKE COMPLETE · NICE ONE', style: AppTextStyle.label),
        const SizedBox(height: StyleConstants.spaceMd),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AppCtaButton(
            label: 'Continue',
            trailingIcon: Icons.arrow_forward,
            onPressed: _onContinue,
          ),
        ),
        const SizedBox(height: StyleConstants.spaceSm),
        AppTextButton(
          label: 'Retake',
          icon: Icons.refresh_rounded,
          onPressed: controller.start,
        ),
      ],
    );
  }

  void _onContinue() {
    // Move to Step 4 — the Results screen calls POST /analyze-delivery with the
    // saved recording, the plan segments and the chosen intent.
    Get.toNamed<void>(Routes.results);
  }

  static String _fmt(int ms) {
    final totalSeconds = ms ~/ 1000;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// The idle "Start" affordance — a large coral record button.
class _StartButton extends StatelessWidget {
  const _StartButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.coralShadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 40),
            ),
          ),
          const SizedBox(height: StyleConstants.spaceSm),
          Text('START', style: AppTextStyle.label),
        ],
      ),
    );
  }
}

/// The small blinking "● REC" pill shown in the top bar while capturing.
class _RecPill extends StatefulWidget {
  const _RecPill();

  @override
  State<_RecPill> createState() => _RecPillState();
}

class _RecPillState extends State<_RecPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0.2).animate(_blink),
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('REC', style: AppTextStyle.label.copyWith(letterSpacing: 2)),
      ],
    );
  }
}
