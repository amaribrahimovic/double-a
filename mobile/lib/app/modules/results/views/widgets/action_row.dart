import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';
import '../../../../core/styles/style_constants.dart';

/// A tappable white row: leading glyph, title, trailing meta + chevron. Used
/// for the "See full breakdown" / "Replay pitch trace" secondary actions.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.meta,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(StyleConstants.radiusMd + 1),
      child: InkWell(
        borderRadius: BorderRadius.circular(StyleConstants.radiusMd + 1),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(StyleConstants.radiusMd + 1),
            border: Border.all(color: AppColors.ink.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.inkMuted),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyle.chip.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // Text(meta, style: AppTextStyle.meta),
              // const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 18, color: AppColors.inkFaint),
            ],
          ),
        ),
      ),
    );
  }
}
