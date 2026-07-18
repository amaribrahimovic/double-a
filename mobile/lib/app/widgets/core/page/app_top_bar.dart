import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';
import '../buttons/app_circle_button.dart';

/// The standard Overtone header: a round ghost back button, a centered title,
/// and a round ghost close button. Optionally shows a [progressLabel]
/// (e.g. `1 / 4`) or a [stepDots] progress row beneath the title.
///
/// See DESIGN.md → AppTopBar.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.onClose,
    this.progressLabel,
    this.stepCount,
    this.stepIndex,
    this.subtitle,
    this.trailing,
    this.showBack = true,
    this.showClose = true,
  });

  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onClose;

  /// Small mono label shown top-right (e.g. `1 / 4`). Ignored if [trailing] set.
  final String? progressLabel;

  /// Segmented dots under the title. [stepIndex] dots are filled coral.
  final int? stepCount;
  final int? stepIndex;

  /// Optional line under the title (e.g. `Hook · Take 3`).
  final String? subtitle;

  /// Replaces the close button when provided.
  final Widget? trailing;

  final bool showBack;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        StyleConstants.screenPadding,
        StyleConstants.spaceSm,
        StyleConstants.screenPadding,
        0,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showBack)
                AppCircleButton(glyph: '‹', glyphSize: 20, onTap: onBack)
              else
                const SizedBox(width: StyleConstants.circleButton),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      title,
                      style: AppTextStyle.appBarTitle,
                      textAlign: TextAlign.center,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(subtitle!, style: AppTextStyle.meta),
                    ],
                    // if (stepCount != null) ...[
                    //   const SizedBox(height: 6),
                    //   _StepDots(count: stepCount!, index: stepIndex ?? 0),
                    // ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                const SizedBox(width: StyleConstants.circleButton),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i <= index;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary
                : AppColors.ink.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}
