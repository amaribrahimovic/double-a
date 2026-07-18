import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';
import '../../../../core/styles/style_constants.dart';

/// The coral "THE ONE NOTE" coaching callout — the single most useful cue plus
/// the audience note, in a soft coral-tinted box (Step 4 design).
class CoachingCallout extends StatelessWidget {
  const CoachingCallout({
    super.key,
    required this.primary,
    required this.audienceNote,
  });

  final String primary;
  final String audienceNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(StyleConstants.radiusLg - 4),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE ONE NOTE',
            style: AppTextStyle.label.copyWith(
              color: AppColors.primaryDark,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(primary, style: AppTextStyle.body.copyWith(fontSize: 14)),
          if (audienceNote.isNotEmpty) ...[
            const SizedBox(height: StyleConstants.spaceSm),
            Text(audienceNote, style: AppTextStyle.body.copyWith(fontSize: 14)),
          ],
        ],
      ),
    );
  }
}
