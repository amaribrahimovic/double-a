import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// A compact ghost/secondary text button — a small coral-tinted pill with an
/// optional leading [icon]. Used for inline actions like "Paste". See DESIGN.md.
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
      child: InkWell(
        borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: AppColors.primaryDark),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: AppTextStyle.chipSelected
                    .copyWith(color: AppColors.primaryDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
