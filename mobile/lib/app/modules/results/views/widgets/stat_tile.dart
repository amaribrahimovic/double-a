import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';
import '../../../../core/styles/style_constants.dart';

/// A small white stat card: a mono label + subtitle on the left and a big
/// number on the right. Used for the Pitch match / Pace supporting stats.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.subtitle,
    required this.value,
  });

  final String label;
  final String subtitle;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(StyleConstants.radiusCard),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.07)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: AppTextStyle.label),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: StyleConstants.spaceSm),
          Text('$value', style: AppTextStyle.numeric),
        ],
      ),
    );
  }
}
