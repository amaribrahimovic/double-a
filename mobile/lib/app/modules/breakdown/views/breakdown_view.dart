import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../../../domain/delivery/entities/segment_breakdown.dart';
import '../../../widgets/core/page/app_scaffold.dart';
import '../../../widgets/core/page/app_top_bar.dart';
import '../controllers/breakdown_controller.dart';
import 'widgets/breakdown_card.dart';

/// Step 4a — the per-segment "full breakdown" of the scored take. A scrollable
/// list of [BreakdownCard]s, one per segment, showing what landed and the
/// mistakes Claude heard. Reached from the Results screen's "See full
/// breakdown" row; the scored plan is already on the session.
class BreakdownView extends GetView<BreakdownController> {
  const BreakdownView({super.key});

  @override
  Widget build(BuildContext context) {
    final segments = controller.segments;
    return AppScaffold(
      scrollable: false,
      topBar: AppTopBar(
        title: 'Full breakdown',
        onBack: () => Get.back<void>(),
        onClose: () => Get.until((route) => route.isFirst),
      ),
      body: segments.isEmpty
          ? const _Empty()
          : _List(
              segments: segments,
              cleanCount: segments.length - controller.segmentsWithMistakes,
              mistakeCount: controller.segmentsWithMistakes,
            ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.segments,
    required this.cleanCount,
    required this.mistakeCount,
  });

  final List<SegmentBreakdown> segments;
  final int cleanCount;
  final int mistakeCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(
        top: StyleConstants.spaceMd,
        bottom: StyleConstants.spaceLg,
      ),
      itemCount: segments.length + 1,
      separatorBuilder: (_, index) =>
          SizedBox(height: index == 0 ? StyleConstants.spaceMd : 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _Header(
            total: segments.length,
            cleanCount: cleanCount,
            mistakeCount: mistakeCount,
          );
        }
        final position = index; // 1-based (header consumed index 0).
        return BreakdownCard(
          index: position,
          segment: segments[position - 1],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.total,
    required this.cleanCount,
    required this.mistakeCount,
  });

  final int total;
  final int cleanCount;
  final int mistakeCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LINE BY LINE',
          style: AppTextStyle.label.copyWith(
            color: AppColors.primaryDark,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'HOW EACH SEGMENT LANDED',
          style: AppTextStyle.meta,
        ),
        const SizedBox(height: StyleConstants.spaceMd),
        Row(
          children: [
            _Tally(
              value: cleanCount,
              label: 'clean',
              color: AppColors.success,
            ),
            const SizedBox(width: StyleConstants.spaceSm),
            _Tally(
              value: mistakeCount,
              label: 'to work on',
              color: AppColors.primary,
            ),
          ],
        ),
      ],
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({
    required this.value,
    required this.label,
    required this.color,
  });

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(StyleConstants.radiusCard),
          border: Border.all(color: AppColors.ink.withValues(alpha: 0.07)),
        ),
        child: Row(
          children: [
            Text(
              '$value',
              style: AppTextStyle.numeric.copyWith(color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: AppTextStyle.label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(StyleConstants.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.segment_rounded,
              size: 40,
              color: AppColors.inkFaint,
            ),
            const SizedBox(height: StyleConstants.spaceMd),
            Text(
              'No breakdown available for this take.',
              textAlign: TextAlign.center,
              style: AppTextStyle.body,
            ),
          ],
        ),
      ),
    );
  }
}
